/// All values you need to fill in live in this file and firebase_options.dart.
/// Search the project for "<<" to find every tagged spot.
class AppConfig {
  // <<FIREBASE_SWITCH>> Set to true AFTER filling lib/firebase_options.dart.
  // While false, login is a local demo (any email/password works).
  static const bool useFirebase = false;

  // <<API_BASE_URL>> Your Flask server, e.g. 'https://your-server.com'
  // Leave empty to run fully on-device (detection still works).
  static const String apiBaseUrl = 'http://localhost:5000';

  // <<API_ENDPOINTS>> Match these to your Flask routes.
  static const String uploadPath = '/api/transactions/upload';
  static const String resultsPath = '/api/results'; // server runs the detection

  // <<API_KEY>> Optional static key sent as X-API-Key (leave empty if unused).
  static const String apiKey = '';

  static bool get useRemoteApi => apiBaseUrl.isNotEmpty;

  // Default detection thresholds (adjustable in the dashboard).
  static const double zThreshold = 3.0;
  static const double iqrMultiplier = 1.5;
  static const int burstCount = 5; // txns ...
  static const int burstWindowMinutes = 10; // ... within this window
  static const int businessStartHour = 6; // before = unusual hour
  static const int businessEndHour = 22; // at/after = unusual hour
}
