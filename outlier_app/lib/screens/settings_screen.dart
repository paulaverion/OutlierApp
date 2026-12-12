import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(t.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final email = AuthService.instance.userEmail;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          FadeSlideIn(
            child: AppCard(
              child: Row(children: [
                CircleAvatar(radius: 28, backgroundColor: cs.primary,
                    child: Text(email[0].toUpperCase(), style: TextStyle(fontSize: 24, color: cs.onPrimary))),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(email, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  const Text('Fraud analyst'),
                ])),
              ]),
            ),
          ),
          _section('Detection'),
          FadeSlideIn(
            delayMs: 80,
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Z-score threshold: ${s.z.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                Slider(
                  value: s.z, min: 1.5, max: 4, divisions: 25,
                  onChanged: s.setZ,
                  onChangeEnd: (_) { if (s.serverMode) runAction(context, s.syncServer()); },
                ),
                const Wrap(spacing: 8, children: [
                  Chip(label: Text('IQR × 1.5')),
                  Chip(label: Text('Burst: 5 in 10 min')),
                  Chip(label: Text('Hours 06:00–22:00')),
                ]),
              ]),
            ),
          ),
          _section('Appearance'),
          FadeSlideIn(
            delayMs: 160,
            child: AppCard(
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto)),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) => s.setTheme(v.first),
                ),
              ),
            ),
          ),
          _section('Notifications'),
          FadeSlideIn(
            delayMs: 240,
            child: const AppCard(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                SwitchListTile(value: false, onChanged: null, title: Text('Push alerts'), subtitle: Text('Coming soon')),
                SwitchListTile(value: false, onChanged: null, title: Text('Daily summary email'), subtitle: Text('Coming soon')),
              ]),
            ),
          ),
          _section('Connection'),
          FadeSlideIn(
            delayMs: 320,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.dns),
                  title: const Text('Detection server'),
                  subtitle: Text(AppConfig.useRemoteApi ? AppConfig.apiBaseUrl : 'Not configured (on-device mode)'),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Authentication'),
                  subtitle: Text(AppConfig.useFirebase ? 'Firebase Authentication' : 'Demo mode'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: AuthService.instance.signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
          TextButton(
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Outlier',
              applicationVersion: '1.0.0',
              children: const [Text('CS 413 Laboratory Activity 1: Transaction Anomaly Detection System')],
            ),
            child: const Text('About'),
          ),
        ]);
      },
    );
  }
}
