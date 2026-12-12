import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/anomaly_detector.dart';

/// Deep indigo-to-violet gradient, so white text stays readable in light and dark themes.
const kBrandGradient = LinearGradient(
  colors: [Color(0xFF312E81), Color(0xFF6D28D9)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

Future<void> runAction(BuildContext c, Future<String?> f) async {
  final e = await f;
  if (e != null && c.mounted) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(e), behavior: SnackBarBehavior.floating));
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(.5),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Fade + slide-up entrance. Use delayMs to stagger list items.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int delayMs;
  const FadeSlideIn({super.key, required this.child, this.delayMs = 0});
  @override
  Widget build(BuildContext context) {
    final total = 450 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Interval(delayMs / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, w) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: w)),
      child: child,
    );
  }
}

class AnimatedCount extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final String suffix;
  final int decimals;
  const AnimatedCount({super.key, required this.value, this.style, this.suffix = '', this.decimals = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: FadeSlideIn(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: cs.primary.withOpacity(.6)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
          ]),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String label, suffix;
  final num value;
  final int decimals;
  final Color color;
  const StatCard({super.key, required this.icon, required this.label, required this.value,
      required this.color, this.suffix = '', this.decimals = 0});
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 16, backgroundColor: color.withOpacity(.15), child: Icon(icon, size: 18, color: color)),
          const SizedBox(height: 10),
          AnimatedCount(value: value, suffix: suffix, decimals: decimals,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      );
}

class TxTile extends StatelessWidget {
  final DetectionResult r;
  const TxTile(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bad = r.isAnomaly;
    final c = bad ? cs.error : cs.primary;
    return AppCard(
      onTap: () => showTxDetail(context, r),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        CircleAvatar(backgroundColor: c.withOpacity(.15),
            child: Icon(bad ? Icons.warning_amber_rounded : Icons.check_rounded, color: c)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.tx.accountId, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${DateFormat('MMM d, HH:mm').format(r.tx.timestamp)}${bad ? '  •  ${r.reasons.first}' : ''}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
        ),
        Text('\$${r.tx.amount.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: FontWeight.w700, color: bad ? cs.error : null)),
      ]),
    );
  }
}

void showTxDetail(BuildContext context, DetectionResult r) {
  final cs = Theme.of(context).colorScheme;
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('\$${r.tx.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
        Text('${r.tx.accountId}  •  ${r.tx.id}', style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(DateFormat('EEEE, MMM d y • HH:mm').format(r.tx.timestamp)),
        const SizedBox(height: 4),
        Text('z-score: ${r.zScore.toStringAsFixed(2)}'),
        const SizedBox(height: 16),
        if (r.isAnomaly)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in r.reasons)
              Chip(avatar: Icon(Icons.flag, size: 16, color: cs.error), label: Text(x)),
          ])
        else
          const Text('No anomalies detected for this transaction.'),
      ]),
    ),
  );
}

class ScatterCard extends StatelessWidget {
  final List<DetectionResult> rs;
  const ScatterCard(this.rs, {super.key});
  Widget _dot(Color c) => Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t0 = rs.map((r) => r.tx.timestamp).reduce((a, b) => a.isBefore(b) ? a : b);
    double x(DetectionResult r) => r.tx.timestamp.difference(t0).inMinutes / 1440.0;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Amount over time', style: TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          _dot(cs.primary.withOpacity(.5)), const Text(' Normal   ', style: TextStyle(fontSize: 12)),
          _dot(cs.error), const Text(' Flagged', style: TextStyle(fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: ScatterChart(ScatterChartData(
            scatterSpots: rs.map((r) => ScatterSpot(x(r), r.tx.amount,
                dotPainter: FlDotCirclePainter(
                    color: r.isAnomaly ? cs.error : cs.primary.withOpacity(.4), radius: r.isAnomaly ? 5 : 3))).toList(),
            titlesData: FlTitlesData(
              topTitles: AxisTitles(), rightTitles: AxisTitles(),
              bottomTitles: AxisTitles(axisNameWidget: const Text('Days', style: TextStyle(fontSize: 11)),
                  sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 44)),
            ),
            gridData: FlGridData(show: true),
            borderData: FlBorderData(show: false),
          )),
        ),
      ]),
    );
  }
}