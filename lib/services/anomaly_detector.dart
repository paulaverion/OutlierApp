import 'dart:math';
import '../config/app_config.dart';
import '../models/transaction.dart';

class DetectionResult {
  final Transaction tx;
  final double zScore;
  final List<String> reasons;
  const DetectionResult(this.tx, this.zScore, this.reasons);
  bool get isAnomaly => reasons.isNotEmpty;

  /// Parses one row of the server's /api/results response.
  factory DetectionResult.fromJson(Map<String, dynamic> j) => DetectionResult(
        Transaction.fromJson(j),
        (j['z_score'] as num).toDouble(),
        List<String>.from(j['reasons'] as List),
      );
}

/// Statistical detector: amount (z-score + IQR fence), frequency (burst), timing.
/// Stats are per-account when the account has >= 5 transactions, else global.
class AnomalyDetector {
  final double zThreshold;
  final double iqrK;
  final int burstCount;
  final Duration burstWindow;
  final int startHour;
  final int endHour;

  AnomalyDetector({
    this.zThreshold = AppConfig.zThreshold,
    this.iqrK = AppConfig.iqrMultiplier,
    this.burstCount = AppConfig.burstCount,
    this.burstWindow = const Duration(minutes: AppConfig.burstWindowMinutes),
    this.startHour = AppConfig.businessStartHour,
    this.endHour = AppConfig.businessEndHour,
  });

  static double _mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;
  static double _std(List<double> v, double m) =>
      sqrt(v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / v.length);
  static double _percentile(List<double> sorted, double p) {
    final pos = (sorted.length - 1) * p;
    final lo = pos.floor(), hi = pos.ceil();
    return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
  }

  List<DetectionResult> analyze(List<Transaction> txs) {
    if (txs.isEmpty) return [];
    final byAcct = <String, List<Transaction>>{};
    for (final t in txs) {
      byAcct.putIfAbsent(t.accountId, () => []).add(t);
    }
    final globalAmts = txs.map((t) => t.amount).toList();
    final out = <String, DetectionResult>{};

    byAcct.forEach((_, list) {
      final amts = (list.length >= 5 ? list.map((t) => t.amount) : globalAmts).toList();
      final m = _mean(amts), s = _std(amts, m);
      final sorted = [...amts]..sort();
      final q1 = _percentile(sorted, .25), q3 = _percentile(sorted, .75);
      final iqr = q3 - q1;
      final byTime = [...list]..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      for (var i = 0; i < byTime.length; i++) {
        final t = byTime[i];
        final reasons = <String>[];
        final z = s == 0 ? 0.0 : (t.amount - m) / s;
        if (z.abs() >= zThreshold) reasons.add('Amount z-score ${z.toStringAsFixed(1)}');
        if (iqr > 0 && (t.amount > q3 + iqrK * iqr || t.amount < q1 - iqrK * iqr)) {
          reasons.add('Amount outside IQR fence');
        }
        var n = 1;
        for (var j = i - 1; j >= 0; j--) {
          if (t.timestamp.difference(byTime[j].timestamp) <= burstWindow) {
            n++;
          } else {
            break;
          }
        }
        if (n >= burstCount) {
          reasons.add('Burst: $n txns in ${burstWindow.inMinutes} min');
        }
        final h = t.timestamp.hour;
        if (h < startHour || h >= endHour) reasons.add('Unusual hour (${h.toString().padLeft(2, '0')}:00)');
        out[t.id] = DetectionResult(t, z, reasons);
      }
    });
    return txs.map((t) => out[t.id]!).toList();
  }
}
