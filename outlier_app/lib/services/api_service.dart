import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/transaction.dart';
import 'anomaly_detector.dart';
import 'auth_service.dart';

/// Talks to the Flask server, which runs the anomaly detection.
/// Only used when AppConfig.apiBaseUrl is set.
class ApiService {
  Future<Map<String, String>> _headers() async {
    final token = await AuthService.instance.idToken();
    return {
      'Content-Type': 'application/json',
      if (AppConfig.apiKey.isNotEmpty) 'X-API-Key': AppConfig.apiKey,
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> upload(List<Transaction> txs) async {
    final r = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.uploadPath}'),
      headers: await _headers(),
      body: jsonEncode(txs.map((t) => t.toJson()).toList()),
    );
    if (r.statusCode >= 300) throw 'Upload failed (${r.statusCode})';
  }

  /// Server-side detection results; [z] overrides the z-score threshold.
  Future<List<DetectionResult>> fetchResults({double? z}) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.resultsPath}')
        .replace(queryParameters: {if (z != null) 'z': '$z'});
    final r = await http.get(uri, headers: await _headers());
    if (r.statusCode >= 300) throw 'Fetch failed (${r.statusCode})';
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    return (body['results'] as List)
        .map((j) => DetectionResult.fromJson(j as Map<String, dynamic>))
        .toList();
  }
}
