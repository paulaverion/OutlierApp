"""Statistical anomaly detection with pandas / NumPy / SciPy.

Pipeline: ingest -> clean -> compute statistics -> flag.
Rules: amount (z-score + IQR fence), frequency (burst), timing (odd hour).
Stats are per account when it has >= min_acct_txns transactions, else global.
"""
import numpy as np
import pandas as pd
from scipy import stats

REQUIRED = ["id", "account_id", "amount", "timestamp"]


def detect(df, z_threshold=3.0, iqr_k=1.5, burst_count=5, burst_window_min=10,
           start_hour=6, end_hour=22, min_acct_txns=5):
    df = df.copy()
    # clean
    df["amount"] = pd.to_numeric(df["amount"], errors="coerce")
    df["timestamp"] = pd.to_datetime(df["timestamp"], utc=True, errors="coerce").dt.tz_localize(None)
    df = df.dropna(subset=["amount", "timestamp"]).sort_values("timestamp").reset_index(drop=True)
    if df.empty:
        return df.assign(z_score=[], reasons=[], is_anomaly=[])

    grp = df.groupby("account_id")["amount"]

    # amount: z-score (SciPy), per account with global fallback
    acct_z = grp.transform(
        lambda s: np.nan_to_num(stats.zscore(s, ddof=0)) if len(s) >= min_acct_txns else np.nan)
    glob_z = pd.Series(np.nan_to_num(stats.zscore(df["amount"], ddof=0)), index=df.index)
    z = acct_z.fillna(glob_z)

    # amount: IQR fence
    def q(p):
        return grp.transform(lambda s: s.quantile(p) if len(s) >= min_acct_txns else np.nan) \
                  .fillna(df["amount"].quantile(p))
    q1, q3 = q(0.25), q(0.75)
    iqr = q3 - q1
    iqr_out = (iqr > 0) & ((df["amount"] > q3 + iqr_k * iqr) | (df["amount"] < q1 - iqr_k * iqr))

    # frequency: transactions by the same account in the trailing window
    burst_n = pd.Series(1, index=df.index)
    secs = (df["timestamp"] - pd.Timestamp(0)).dt.total_seconds()
    for _, idx in df.groupby("account_id").groups.items():
        t = secs.loc[idx].to_numpy()  # already sorted by time
        left = np.searchsorted(t, t - burst_window_min * 60, side="left")
        burst_n.loc[idx] = np.arange(len(t)) - left + 1

    hour = df["timestamp"].dt.hour
    odd = (hour < start_hour) | (hour >= end_hour)

    reasons = []
    for i in range(len(df)):
        r = []
        if abs(z.iat[i]) >= z_threshold:
            r.append(f"Amount z-score {z.iat[i]:.1f}")
        if iqr_out.iat[i]:
            r.append("Amount outside IQR fence")
        if burst_n.iat[i] >= burst_count:
            r.append(f"Burst: {int(burst_n.iat[i])} txns in {burst_window_min} min")
        if odd.iat[i]:
            r.append(f"Unusual hour ({hour.iat[i]:02d}:00)")
        reasons.append(r)

    df["z_score"] = z.round(2)
    df["reasons"] = reasons
    df["is_anomaly"] = [bool(r) for r in reasons]
    return df
