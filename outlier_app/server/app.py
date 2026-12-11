import os
import sqlite3
from functools import wraps

import pandas as pd
from flask import Flask, g, jsonify, request
from flask_cors import CORS

import config
from detector import REQUIRED, detect

app = Flask(__name__)
CORS(app)

SCHEMA = """CREATE TABLE IF NOT EXISTS transactions(
  id TEXT PRIMARY KEY, account_id TEXT NOT NULL, amount REAL NOT NULL,
  timestamp TEXT NOT NULL, label TEXT,
  is_anomaly INTEGER DEFAULT 0, z_score REAL DEFAULT 0, reasons TEXT DEFAULT '[]')"""


# ---------- auth ----------
_fb_ready = False
if config.FIREBASE_CREDENTIALS_PATH:
    import firebase_admin
    from firebase_admin import auth as fb_auth, credentials
    firebase_admin.initialize_app(credentials.Certificate(config.FIREBASE_CREDENTIALS_PATH))
    _fb_ready = True


def require_auth(f):
    @wraps(f)
    def wrapper(*a, **kw):
        if config.API_KEY and request.headers.get("X-API-Key") != config.API_KEY:
            return jsonify(error="Invalid API key"), 401
        if _fb_ready:
            h = request.headers.get("Authorization", "")
            if not h.startswith("Bearer "):
                return jsonify(error="Missing token"), 401
            try:
                fb_auth.verify_id_token(h[7:])
            except Exception:
                return jsonify(error="Invalid token"), 401
        return f(*a, **kw)
    return wrapper


# ---------- db ----------
def db():
    if "db" not in g:
        g.db = sqlite3.connect(config.DB_PATH)
    return g.db


@app.teardown_appcontext
def close_db(_):
    conn = g.pop("db", None)
    if conn is not None:
        conn.close()


def store(conn, rows, replace=True):
    if replace:
        conn.execute("DELETE FROM transactions")
    conn.executemany(
        "INSERT OR REPLACE INTO transactions(id,account_id,amount,timestamp,label) VALUES(?,?,?,?,?)",
        [(str(r["id"]), str(r["account_id"]), float(r["amount"]), str(r["timestamp"]), r.get("label"))
         for r in rows])
    conn.commit()


def init_db():
    conn = sqlite3.connect(config.DB_PATH)
    conn.execute(SCHEMA)
    if conn.execute("SELECT COUNT(*) FROM transactions").fetchone()[0] == 0 \
            and os.path.exists(config.SEED_CSV):
        df = pd.read_csv(config.SEED_CSV)
        store(conn, df.astype(object).where(df.notna(), None).to_dict("records"))
    conn.close()


init_db()


# ---------- routes ----------
@app.get("/api/health")
def health():
    return jsonify(status="ok")


@app.post("/api/transactions/upload")
@require_auth
def upload():
    rows = request.get_json(silent=True)
    if not isinstance(rows, list) or not rows:
        return jsonify(error="Body must be a non-empty JSON list"), 400
    for r in rows:
        if any(k not in r for k in REQUIRED):
            return jsonify(error=f"Each row needs: {', '.join(REQUIRED)}"), 400
    store(db(), rows, replace=request.args.get("replace", "true") != "false")
    return jsonify(stored=len(rows)), 201


@app.get("/api/results")
@require_auth
def results():
    p = request.args
    params = dict(
        z_threshold=float(p.get("z", config.Z_THRESHOLD)),
        iqr_k=float(p.get("iqr", config.IQR_K)),
        burst_count=int(p.get("burst", config.BURST_COUNT)),
        burst_window_min=int(p.get("window", config.BURST_WINDOW_MIN)),
        start_hour=config.START_HOUR, end_hour=config.END_HOUR)
    conn = db()
    df = pd.read_sql_query("SELECT id,account_id,amount,timestamp,label FROM transactions", conn)
    out = detect(df, **params)
    if out.empty:
        return jsonify(summary={"total": 0, "flagged": 0}, results=[])

    # persist flag status
    import json
    conn.executemany(
        "UPDATE transactions SET is_anomaly=?, z_score=?, reasons=? WHERE id=?",
        [(int(r.is_anomaly), float(r.z_score), json.dumps(r.reasons), r.id) for r in out.itertuples()])
    conn.commit()

    summary = {"total": len(out), "flagged": int(out.is_anomaly.sum()),
               "accounts": int(out.account_id.nunique()), "params": params}
    summary["rate"] = round(summary["flagged"] / summary["total"], 4)
    if out["label"].notna().any():  # synthetic data carries ground truth
        truth = out["label"].notna() & (out["label"] != "normal")
        tp = int((truth & out.is_anomaly).sum())
        fp = int((~truth & out.is_anomaly).sum())
        fn = int((truth & ~out.is_anomaly).sum())
        summary["evaluation"] = {
            "true_positives": tp, "false_positives": fp, "false_negatives": fn,
            "precision": round(tp / (tp + fp), 3) if tp + fp else None,
            "recall": round(tp / (tp + fn), 3) if tp + fn else None}

    if p.get("flagged") == "true":
        out = out[out.is_anomaly]
    rows = [{"id": r.id, "account_id": r.account_id, "amount": float(r.amount),
             "timestamp": r.timestamp.strftime("%Y-%m-%dT%H:%M:%S"),
             "z_score": float(r.z_score), "is_anomaly": r.is_anomaly,
             "reasons": r.reasons, "label": r.label if isinstance(r.label, str) else None}
            for r in out.itertuples()]
    return jsonify(summary=summary, results=rows)


@app.errorhandler(ValueError)
def bad_value(e):
    return jsonify(error=f"Bad parameter: {e}"), 400


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
