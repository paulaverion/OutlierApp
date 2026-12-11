import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// <<FIREBASE_CREDENTIALS>> Fill these from Firebase Console > Project settings,
/// or overwrite this whole file by running `flutterfire configure`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not configured');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: '', // <<FIREBASE_ANDROID_API_KEY>>
    appId: '', // <<FIREBASE_ANDROID_APP_ID>>
    messagingSenderId: '', // <<FIREBASE_SENDER_ID>>
    projectId: '', // <<FIREBASE_PROJECT_ID>>
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: '', // <<FIREBASE_IOS_API_KEY>>
    appId: '', // <<FIREBASE_IOS_APP_ID>>
    messagingSenderId: '', // <<FIREBASE_SENDER_ID>>
    projectId: '', // <<FIREBASE_PROJECT_ID>>
    iosBundleId: '', // <<FIREBASE_IOS_BUNDLE_ID>>
  );
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: '', // <<FIREBASE_WEB_API_KEY>>
    appId: '', // <<FIREBASE_WEB_APP_ID>>
    messagingSenderId: '', // <<FIREBASE_SENDER_ID>>
    projectId: '', // <<FIREBASE_PROJECT_ID>>
    authDomain: '', // <<FIREBASE_AUTH_DOMAIN>>
  );
}
