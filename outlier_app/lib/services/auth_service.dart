import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();
  final ValueNotifier<bool> signedIn = ValueNotifier(false);
  String? _email;
  String get userEmail {
    final e = AppConfig.useFirebase ? FirebaseAuth.instance.currentUser?.email : _email;
    return (e == null || e.trim().isEmpty) ? 'analyst' : e.trim();
  }
  void init() {
    if (AppConfig.useFirebase) {
      FirebaseAuth.instance.authStateChanges().listen((u) => signedIn.value = u != null);
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn(String email, String pass) => _run(() async {
        _email = email;
        if (AppConfig.useFirebase) {
          await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
        } else {
          signedIn.value = true; // demo mode
        }
      });

  Future<String?> register(String email, String pass) => _run(() async {
        _email = email;
        if (AppConfig.useFirebase) {
          await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
        } else {
          signedIn.value = true; // demo mode
        }
      });

  Future<void> signOut() async {
    if (AppConfig.useFirebase) await FirebaseAuth.instance.signOut();
    signedIn.value = false;
  }

  /// ID token the Flask backend verifies on protected routes.
  Future<String?> idToken() async =>
      AppConfig.useFirebase ? await FirebaseAuth.instance.currentUser?.getIdToken() : null;

  Future<String?> _run(Future<void> Function() f) async {
    try {
      await f();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    } catch (e) {
      return '$e';
    }
  }
}
