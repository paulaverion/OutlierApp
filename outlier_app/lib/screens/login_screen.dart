import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';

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
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.shield_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                Text('Outlier', style: Theme.of(context).textTheme.headlineMedium),
                const Text('Transaction Anomaly Detection'),
                const SizedBox(height: 24),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: _pass, obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
                if (_error != null)
                  Padding(padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity,
                    child: FilledButton(onPressed: _busy ? null : _submit,
                        child: Text(_register ? 'Create account' : 'Sign in'))),
                TextButton(onPressed: () => setState(() => _register = !_register),
                    child: Text(_register ? 'Have an account? Sign in' : 'No account? Register')),
                if (!AppConfig.useFirebase)
                  const Text('Demo mode: Firebase not configured, any login works.',
                      style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
              ]),
            ),
          ),
        ),
      );
}
