import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  static const _rules = [
    ('Amount spikes (z-score)', 'Amount z-score', Icons.trending_up),
    ('Outside IQR fence', 'Amount outside', Icons.straighten),
    ('Rapid bursts', 'Burst', Icons.speed),
    ('Odd hours', 'Unusual hour', Icons.nightlight_round),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final cs = Theme.of(context).colorScheme;
          final res = AppState.instance.results;
          final counts = [for (final r in _rules) res.where((x) => x.reasons.any((m) => m.startsWith(r.$2))).length];
          final top = counts.fold<int>(1, (a, b) => b > a ? b : a);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            FadeSlideIn(
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Why transactions were flagged', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 14),
                  for (var i = 0; i < _rules.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(children: [
                        Row(children: [
                          Icon(_rules[i].$3, size: 18, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_rules[i].$1)),
                          Text('${counts[i]}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: counts[i] / top),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(value: v, minHeight: 8),
                          ),
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Coming soon', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final (i, t) in [
              (Icons.picture_as_pdf, 'Export PDF report'),
              (Icons.mail_outline, 'Email alerts for new anomalies'),
              (Icons.edit_note, 'Case notes and review status'),
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FadeSlideIn(
                  delayMs: 150 + i * 80,
                  child: Opacity(
                    opacity: .6,
                    child: AppCard(
                      child: Row(children: [
                        Icon(t.$1), const SizedBox(width: 12), Expanded(child: Text(t.$2)),
                        const Chip(label: Text('Soon'), visualDensity: VisualDensity.compact),
                      ]),
                    ),
                  ),
                ),
              ),
          ]);
        },
      );
}
