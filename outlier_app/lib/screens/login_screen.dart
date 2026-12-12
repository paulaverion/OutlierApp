import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(), _pass = TextEditingController();
  bool _busy = false, _register = false;
  String? _error;

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    final auth = AuthService.instance;
    final err = _register
        ? await auth.register(_email.text.trim(), _pass.text)
        : await auth.signIn(_email.text.trim(), _pass.text);
    if (mounted) setState(() { _busy = false; _error = err; });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: kBrandGradient,
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.elasticOut,
                  builder: (_, v, w) => Transform.scale(scale: v, child: w),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.18), shape: BoxShape.circle),
                    child: const Icon(Icons.shield_outlined, size: 52, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Outlier', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white)),
                const Text('Transaction Anomaly Detection', style: TextStyle(color: Colors.white, fontSize: 15)),
                const SizedBox(height: 28),
                FadeSlideIn(
                  delayMs: 200,
                  child: Material(
                    color: cs.surface,
                    elevation: 8,
                    borderRadius: BorderRadius.circular(28),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline), border: OutlineInputBorder())),
                        const SizedBox(height: 12),
                        TextField(controller: _pass, obscureText: true,
                            decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline), border: OutlineInputBorder())),
                        if (_error != null)
                          Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: cs.error))),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : Text(_register ? 'Create account' : 'Sign in'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _register = !_register),
                          child: Text(_register ? 'Have an account? Sign in' : 'No account? Register'),
                        ),
                        if (!AppConfig.useFirebase)
                          const Text('Demo mode: any login works.', style: TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}