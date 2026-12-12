import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Widget _pill(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.black.withOpacity(.25), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final res = s.results, fl = s.flagged;
        final rate = res.isEmpty ? 0.0 : fl.length * 100 / res.length;
        final accounts = res.map((r) => r.tx.accountId).toSet().length;
        final maxZ = res.isEmpty ? 0.0 : res.map((r) => r.zScore.abs()).reduce((a, b) => a > b ? a : b);
        final top = ([...fl]..sort((a, b) => b.zScore.abs().compareTo(a.zScore.abs()))).take(3).toList();
        final name = AuthService.instance.userEmail.split('@').first;

        return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: kBrandGradient,
                boxShadow: [BoxShadow(color: const Color(0xFF312E81).withOpacity(.35), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hello, $name', style: const TextStyle(color: Colors.white, fontSize: 15)),
                AnimatedCount(value: fl.length,
                    style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w800)),
                const Text('transactions flagged', style: TextStyle(color: Colors.white)),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _pill('${rate.toStringAsFixed(1)}% of ${res.length}'),
                  _pill(s.serverMode ? 'Server detection' : 'On-device detection'),
                ]),
              ]),
            ),
          ),
          if (s.busy)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ClipRRect(borderRadius: BorderRadius.circular(8), child: const LinearProgressIndicator()),
            ),
          const SizedBox(height: 14),
          FadeSlideIn(
            delayMs: 100,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: s.loadSample, icon: const Icon(Icons.science), label: const Text('Sample data')),
              FilledButton.tonalIcon(
                  onPressed: () => runAction(context, s.importCsv()),
                  icon: const Icon(Icons.upload_file), label: const Text('Import CSV')),
              if (AppConfig.useRemoteApi)
                FilledButton.tonalIcon(
                    onPressed: () => runAction(context, s.syncServer()),
                    icon: const Icon(Icons.cloud_sync), label: const Text('Server detection')),
            ]),
          ),
          const SizedBox(height: 16),
          if (res.isEmpty)
            const EmptyState(icon: Icons.insights, title: 'No data yet',
                subtitle: 'Load the sample data or import a CSV to start detecting anomalies.')
          else ...[
            FadeSlideIn(delayMs: 150, child: Row(children: [
              Expanded(child: StatCard(icon: Icons.account_balance, label: 'Accounts', value: accounts, color: cs.primary)),
              const SizedBox(width: 10),
              Expanded(child: StatCard(icon: Icons.percent, label: 'Flag rate', value: rate, decimals: 1, suffix: '%', color: cs.error)),
              const SizedBox(width: 10),
              Expanded(child: StatCard(icon: Icons.bolt, label: 'Highest z', value: maxZ, decimals: 1, color: cs.tertiary)),
            ])),
            const SizedBox(height: 14),
            FadeSlideIn(delayMs: 250, child: ScatterCard(res)),
            const SizedBox(height: 18),
            const Text('Top alerts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (var i = 0; i < top.length; i++)
              Padding(padding: const EdgeInsets.only(bottom: 8),
                  child: FadeSlideIn(delayMs: 350 + i * 80, child: TxTile(top[i]))),
          ],
        ]);
      },
    );
  }
}