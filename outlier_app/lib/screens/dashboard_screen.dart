import 'dart:convert';
import 'dart:math';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_config.dart';
import '../models/transaction.dart';
import '../services/anomaly_detector.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Transaction> _txs = [];
  List<DetectionResult>? _remote; // server results; null = detect on-device
  double _z = AppConfig.zThreshold;
  bool _onlyFlagged = true;
  final _fmt = DateFormat('MMM d, HH:mm');

  void _msg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _loadSample() {
    final r = Random(42);
    final base = DateTime.now().subtract(const Duration(days: 14));
    final list = <Transaction>[];
    var id = 0;
    for (final acct in ['ACC-1001', 'ACC-1002', 'ACC-1003']) {
      for (var i = 0; i < 50; i++) {
        final ts = base.add(Duration(days: r.nextInt(14), hours: 9 + r.nextInt(9), minutes: r.nextInt(60)));
        list.add(Transaction(id: 'T${id++}', accountId: acct, amount: 50 + r.nextDouble() * 250, timestamp: ts));
      }
    }
    final t0 = base.add(const Duration(days: 10, hours: 11));
    list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1001', amount: 9500, timestamp: t0)); // huge amount
    list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1002', amount: 120, // 3 AM
        timestamp: base.add(const Duration(days: 6, hours: 3))));
    for (var i = 0; i < 6; i++) { // burst
      list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1003', amount: 90 + i * 5.0,
          timestamp: base.add(Duration(days: 8, hours: 14, minutes: i))));
    }
    setState(() { _txs = list; _remote = null; });
  }

  Future<void> _importCsv() async {
    try {
      final f = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv'], withData: true);
      if (f == null || f.files.single.bytes == null) return;
      final rows = const CsvToListConverter(eol: '\n').convert(utf8.decode(f.files.single.bytes!).replaceAll('\r', ''));
      final h = rows.first.map((e) => '$e'.trim().toLowerCase()).toList();
      final ia = h.indexOf('account_id'), im = h.indexOf('amount'), it = h.indexOf('timestamp'), ii = h.indexOf('id');
      if (ia < 0 || im < 0 || it < 0) throw 'CSV needs columns: account_id, amount, timestamp (optional: id)';
      final list = <Transaction>[];
      for (var i = 1; i < rows.length; i++) {
        final r = rows[i];
        if (r.length <= max(ia, max(im, it))) continue;
        list.add(Transaction(
          id: ii >= 0 ? '${r[ii]}' : 'R$i',
          accountId: '${r[ia]}',
          amount: (r[im] as num).toDouble(),
          timestamp: DateTime.parse('${r[it]}'),
        ));
      }
      if (AppConfig.useRemoteApi) {
        await ApiService().upload(list);
        await _syncApi();
      } else {
        setState(() { _txs = list; _remote = null; });
      }
    } catch (e) {
      _msg('$e');
    }
  }

  Future<void> _syncApi() async {
    try {
      final res = await ApiService().fetchResults(z: _z);
      setState(() => _remote = res);
    } catch (e) {
      _msg('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _remote ?? AnomalyDetector(zThreshold: _z).analyze(_txs);
    final flagged = results.where((r) => r.isAnomaly).toList();
    final shown = _onlyFlagged ? flagged : results;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Outlier'), actions: [
        IconButton(icon: const Icon(Icons.logout), tooltip: 'Sign out', onPressed: AuthService.instance.signOut),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: _loadSample, icon: const Icon(Icons.science), label: const Text('Sample data')),
          OutlinedButton.icon(onPressed: _importCsv, icon: const Icon(Icons.upload_file), label: const Text('Import CSV')),
          if (AppConfig.useRemoteApi)
            OutlinedButton.icon(onPressed: _syncApi, icon: const Icon(Icons.cloud_download), label: const Text('Server detection')),
        ]),
        const SizedBox(height: 12),
        Text('Z-score threshold: ${_z.toStringAsFixed(1)}  •  detection: ${_remote != null ? 'server' : 'on-device'}'),
        Slider(value: _z, min: 1.5, max: 4, divisions: 25,
            onChanged: (v) => setState(() => _z = v),
            onChangeEnd: (_) { if (_remote != null) _syncApi(); }),
        Row(children: [
          _stat('Transactions', '${results.length}', cs.primary),
          _stat('Flagged', '${flagged.length}', cs.error),
          _stat('Rate', results.isEmpty ? '-' : '${(flagged.length * 100 / results.length).toStringAsFixed(1)}%', cs.tertiary),
        ]),
        const SizedBox(height: 16),
        if (results.isNotEmpty) SizedBox(height: 240, child: _chart(results, cs)),
        SwitchListTile(title: const Text('Show flagged only'), value: _onlyFlagged,
            onChanged: (v) => setState(() => _onlyFlagged = v)),
        if (results.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Load sample data or import a CSV to begin.'))),
        ...shown.take(200).map((r) => ListTile(
              leading: Icon(r.isAnomaly ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                  color: r.isAnomaly ? cs.error : Colors.green),
              title: Text('${r.tx.accountId}  •  \$${r.tx.amount.toStringAsFixed(2)}'),
              subtitle: Text('${_fmt.format(r.tx.timestamp)}${r.isAnomaly ? '\n${r.reasons.join(' • ')}' : ''}'),
              isThreeLine: r.isAnomaly,
            )),
      ]),
    );
  }

  Widget _stat(String label, String value, Color c) => Expanded(
        child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: c)),
          Text(label, style: const TextStyle(fontSize: 12)),
        ]))),
      );

  Widget _chart(List<DetectionResult> rs, ColorScheme cs) {
    final t0 = rs.map((r) => r.tx.timestamp).reduce((a, b) => a.isBefore(b) ? a : b);
    double x(DetectionResult r) => r.tx.timestamp.difference(t0).inMinutes / 1440.0; // days
    return ScatterChart(ScatterChartData(
      scatterSpots: rs.map((r) => ScatterSpot(x(r), r.tx.amount,
          dotPainter: FlDotCirclePainter(color: r.isAnomaly ? cs.error : cs.primary.withOpacity(.4), radius: r.isAnomaly ? 5 : 3))).toList(),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
        bottomTitles: AxisTitles(axisNameWidget: const Text('Days', style: TextStyle(fontSize: 11)),
            sideTitles: const SideTitles(showTitles: true, reservedSize: 28)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 44)),
      ),
      gridData: const FlGridData(show: true),
      borderData: FlBorderData(show: false),
    ));
  }
}
