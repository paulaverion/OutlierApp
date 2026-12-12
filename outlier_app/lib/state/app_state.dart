import 'dart:convert';
import 'dart:math';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/transaction.dart';
import '../services/anomaly_detector.dart';
import '../services/api_service.dart';

/// Shared state for every tab: data, detection results, settings.
class AppState extends ChangeNotifier {
  AppState._();
  static final instance = AppState._();

  List<Transaction> txs = [];
  List<DetectionResult>? remote; // server results; null = detect on-device
  List<DetectionResult>? _cache;
  double z = AppConfig.zThreshold;
  bool busy = false;
  ThemeMode themeMode = ThemeMode.system;

  bool get serverMode => remote != null;
  List<DetectionResult> get results =>
      _cache ??= remote ?? AnomalyDetector(zThreshold: z).analyze(txs);
  List<DetectionResult> get flagged => results.where((r) => r.isAnomaly).toList();

  void _set(void Function() f) {
    f();
    _cache = null;
    notifyListeners();
  }

  void setZ(double v) => _set(() => z = v);
  void setTheme(ThemeMode m) => _set(() => themeMode = m);
  void loadSample() => _set(() {
        txs = _sample();
        remote = null;
      });

  Future<String?> syncServer() => _guard(() async {
        final res = await ApiService().fetchResults(z: z);
        _set(() => remote = res);
      });

  Future<String?> importCsv() => _guard(() async {
        final f = await FilePicker.platform
            .pickFiles(type: FileType.custom, allowedExtensions: ['csv'], withData: true);
        if (f == null || f.files.single.bytes == null) return;
        final rows = CsvToListConverter(eol: '\n')
            .convert(utf8.decode(f.files.single.bytes!).replaceAll('\r', ''));
        final h = rows.first.map((e) => '$e'.trim().toLowerCase()).toList();
        final ia = h.indexOf('account_id'), im = h.indexOf('amount');
        final it = h.indexOf('timestamp'), ii = h.indexOf('id');
        if (ia < 0 || im < 0 || it < 0) {
          throw 'CSV needs columns: account_id, amount, timestamp (optional: id)';
        }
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
          final res = await ApiService().fetchResults(z: z);
          _set(() { txs = list; remote = res; });
        } else {
          _set(() { txs = list; remote = null; });
        }
      });

  Future<String?> _guard(Future<void> Function() f) async {
    busy = true;
    notifyListeners();
    try {
      await f();
      return null;
    } catch (e) {
      return '$e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  List<Transaction> _sample() {
    final r = Random(42);
    final base = DateTime.now().subtract(const Duration(days: 14));
    final list = <Transaction>[];
    var id = 0;
    for (final acct in ['ACC-1001', 'ACC-1002', 'ACC-1003', 'ACC-1004', 'ACC-1005']) {
      for (var i = 0; i < 50; i++) {
        final ts = base.add(Duration(days: r.nextInt(14), hours: 9 + r.nextInt(9), minutes: r.nextInt(60)));
        list.add(Transaction(id: 'T${id++}', accountId: acct, amount: 50 + r.nextDouble() * 250, timestamp: ts));
      }
    }
    list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1001', amount: 9500,
        timestamp: base.add(const Duration(days: 10, hours: 11))));
    list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1002', amount: 120,
        timestamp: base.add(const Duration(days: 6, hours: 3))));
    list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1004', amount: 4200,
        timestamp: base.add(const Duration(days: 3, hours: 2, minutes: 15))));
    for (var i = 0; i < 6; i++) {
      list.add(Transaction(id: 'T${id++}', accountId: 'ACC-1003', amount: 90 + i * 5.0,
          timestamp: base.add(Duration(days: 8, hours: 14, minutes: i))));
    }
    return list;
  }
}
