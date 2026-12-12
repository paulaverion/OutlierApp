"""Server settings. Search the project for "<<" to find every tagged spot."""
import os

DB_PATH = os.environ.get("OUTLIER_DB", "outlier.db")

# <<FIREBASE_SERVICE_ACCOUNT_PATH>> Path to your Firebase Admin service-account JSON
# (Firebase Console > Project settings > Service accounts > Generate new private key).
# Empty = Firebase token check is OFF (local dev only).
FIREBASE_CREDENTIALS_PATH = os.environ.get("FIREBASE_CREDENTIALS_PATH", "")

# <<API_KEY>> Optional. If set, clients must send a matching X-API-Key header.
# Must equal AppConfig.apiKey in the Flutter app.
API_KEY = os.environ.get("OUTLIER_API_KEY", "")

# Loaded automatically on first start if the database is empty.
SEED_CSV = os.path.join(os.path.dirname(__file__), "data", "synthetic_transactions.csv")

# Default detection thresholds (overridable per request).
Z_THRESHOLD = 3.0
IQR_K = 1.5
BURST_COUNT = 5
BURST_WINDOW_MIN = 10
START_HOUR = 6   # before this hour = unusual
END_HOUR = 22    # from this hour on = unusual
