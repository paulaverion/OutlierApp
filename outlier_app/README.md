# Outlier - CS 413 LA1 (Flutter app + Flask server)

The Flask server does the anomaly detection; the Flutter app uploads data and
displays results. With no API URL set, the app falls back to on-device detection.

## 1. Server
    cd server
    pip install -r requirements.txt
    python generate_data.py        # optional: regenerates data/synthetic_transactions.csv
    python app.py                  # http://localhost:5000

The database auto-loads the synthetic dataset (20 accounts, ~1,260 transactions,
labelled injected anomalies) on first start. `GET /api/results` returns the
flagged transactions plus a summary with precision/recall against the labels.

Endpoints: `GET /api/health`, `POST /api/transactions/upload` (JSON list),
`GET /api/results?z=3&iqr=1.5&burst=5&window=10&flagged=true`.

## 2. Flutter app
    flutter create --project-name outlier_app .
    flutter pub get
    flutter run
Set `apiBaseUrl` (below). Android emulator reaches your PC at http://10.0.2.2:5000.
In the app tap "Server detection" (or import a CSV to upload it to the server).

## 3. Credentials  (search the project for "<<")
| Tag | File |
|---|---|
| <<API_BASE_URL>>, <<API_ENDPOINTS>>, <<API_KEY>> | lib/config/app_config.dart |
| <<FIREBASE_SWITCH>> | lib/config/app_config.dart (set useFirebase = true when ready) |
| <<FIREBASE_CREDENTIALS>> + per-platform tags | lib/firebase_options.dart (or `flutterfire configure`) |
| <<FIREBASE_SERVICE_ACCOUNT_PATH>> | server/config.py (or env FIREBASE_CREDENTIALS_PATH) |
| <<API_KEY>> | server/config.py (or env OUTLIER_API_KEY); must match the app's key |

Server auth is OFF until you set the service-account path / API key.

## Detection rules (server/detector.py)
- Amount: z-score >= threshold, or outside Q1/Q3 +- 1.5*IQR
- Frequency: >= 5 txns by one account within 10 minutes
- Timing: before 06:00 or from 22:00
Stats are per account (>= 5 txns) else global.
