"""Synthetic bank transactions: 20 accounts, ~30 days, with labelled injected anomalies.
Usage: python generate_data.py [--days 30] [--seed 42]
Labels: normal | large_amount | burst | odd_hour | large_amount_odd_hour
"""
import argparse
import numpy as np
import pandas as pd
from datetime import datetime, timedelta

ap = argparse.ArgumentParser()
ap.add_argument("--days", type=int, default=30)
ap.add_argument("--seed", type=int, default=42)
ap.add_argument("--out", default="data/synthetic_transactions.csv")
a = ap.parse_args()

rng = np.random.default_rng(a.seed)
start = datetime(2026, 11, 1)
rows = []


def add(acct, ts, amt, label):
    rows.append({"account_id": acct, "amount": round(float(amt), 2),
                 "timestamp": ts.strftime("%Y-%m-%dT%H:%M:%S"), "label": label})


for n in range(20):
    acct = f"ACC-{1001 + n}"
    typical = rng.uniform(40, 400)            # account's typical spend
    sigma = rng.uniform(0.25, 0.45)           # spread (log-normal)
    per_day = rng.uniform(1.0, 3.0)           # avg txns/day
    hour_c = rng.uniform(11, 16)              # habitual time of day
    normal_ts = []
    for d in range(a.days):
        for _ in range(rng.poisson(per_day)):
            h = float(np.clip(rng.normal(hour_c, 2.5), 7, 21.5))
            ts = start + timedelta(days=d, hours=h, minutes=int(rng.integers(0, 60)) % 60)
            ts = ts.replace(hour=int(h), minute=int((h % 1) * 60))
            normal_ts.append(ts)
            add(acct, ts, rng.lognormal(np.log(typical), sigma), "normal")

    # inject anomalies (each account gets a random mix)
    for _ in range(rng.integers(0, 3)):       # spikes in amount
        ts = start + timedelta(days=int(rng.integers(0, a.days)), hours=int(rng.integers(9, 19)))
        add(acct, ts, typical * rng.uniform(10, 25), "large_amount")
    if rng.random() < 0.5:                    # burst of rapid transactions
        t0 = start + timedelta(days=int(rng.integers(0, a.days)), hours=int(rng.integers(9, 19)))
        for k in range(int(rng.integers(6, 10))):
            add(acct, t0 + timedelta(seconds=int(k * rng.integers(40, 80))),
                rng.lognormal(np.log(typical), sigma), "burst")
    for _ in range(rng.integers(0, 3)):       # odd hours
        ts = start + timedelta(days=int(rng.integers(0, a.days)), hours=int(rng.integers(0, 5)),
                               minutes=int(rng.integers(0, 60)))
        add(acct, ts, rng.lognormal(np.log(typical), sigma), "odd_hour")
    if rng.random() < 0.3:                    # big amount at night
        ts = start + timedelta(days=int(rng.integers(0, a.days)), hours=3, minutes=int(rng.integers(0, 60)))
        add(acct, ts, typical * rng.uniform(12, 30), "large_amount_odd_hour")

df = pd.DataFrame(rows).sort_values("timestamp").reset_index(drop=True)
df.insert(0, "id", [f"T{i:05d}" for i in range(1, len(df) + 1)])
df.to_csv(a.out, index=False)
print(f"{len(df)} transactions, {df.account_id.nunique()} accounts -> {a.out}")
print(df.label.value_counts().to_string())
