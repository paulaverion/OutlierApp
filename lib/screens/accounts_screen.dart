import 'dart:math';
import 'package:flutter/material.dart';
import '../services/anomaly_detector.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  double _rate(List<DetectionResult> l) => l.where((r) => r.isAnomaly).length / l.length;

  void _sheet(BuildContext context, String acct, List<DetectionResult> l) {
    final bad = l.where((r) => r.isAnomaly).toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .7),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Text(acct, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text('${l.length} transactions • ${bad.length} flagged'),
          const SizedBox(height: 12),
          if (bad.isEmpty) const Text('No flagged transactions for this account.'),
          for (final r in bad) Padding(padding: const EdgeInsets.only(bottom: 8), child: TxTile(r)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final by = <String, List<DetectionResult>>{};
          for (final r in AppState.instance.results) {
            by.putIfAbsent(r.tx.accountId, () => []).add(r);
          }
          if (by.isEmpty) {
            return const EmptyState(icon: Icons.account_balance, title: 'No accounts yet',
                subtitle: 'Accounts appear here once you load transactions.');
          }
          final accts = by.entries.toList()..sort((a, b) => _rate(b.value).compareTo(_rate(a.value)));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: accts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final e = accts[i];
              final rate = _rate(e.value);
              final (label, color) = rate >= .15
                  ? ('High risk', Colors.red)
                  : rate >= .07 ? ('Medium', Colors.orange) : ('Low', Colors.green);
              final avg = e.value.map((r) => r.tx.amount).reduce((a, b) => a + b) / e.value.length;
              return FadeSlideIn(
                delayMs: min(i, 8) * 50,
                child: AppCard(
                  onTap: () => _sheet(context, e.key, e.value),
                  child: Column(children: [
                    Row(children: [
                      CircleAvatar(backgroundColor: color.withOpacity(.15), child: Icon(Icons.person, color: color)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${e.value.length} txns • ${e.value.where((r) => r.isAnomaly).length} flagged • avg \$${avg.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12)),
                      ])),
                      Chip(label: Text(label), backgroundColor: color.withOpacity(.15),
                          side: BorderSide.none, visualDensity: VisualDensity.compact),
                    ]),
                    const SizedBox(height: 10),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: (rate / .3).clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(value: v, minHeight: 8, color: color, backgroundColor: color.withOpacity(.12)),
                      ),
                    ),
                  ]),
                ),
              );
            },
          );
        },
      );
}
