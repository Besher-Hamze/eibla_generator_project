import 'dart:convert';
import 'package:http/http.dart' as http;
import 'server_config.dart';

class ApiClient {
  String? _token;

  void setToken(String? token) => _token = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<dynamic> get(String path) async {
    final base = await ServerConfig.getBaseUrl();
    final res = await http.get(
      Uri.parse('$base$path'),
      headers: _headers,
    );
    return _handle(res);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final base = await ServerConfig.getBaseUrl();
    final res = await http.post(
      Uri.parse('$base$path'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    final base = await ServerConfig.getBaseUrl();
    final res = await http.patch(
      Uri.parse('$base$path'),
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    );
    return _handle(res);
  }

  /// Test connectivity without auth (401 = server reachable).
  static Future<({bool ok, String message})> testConnection(String host, String port) async {
    final url = ServerConfig.buildBaseUrl(host, port);
    try {
      final res = await http
          .get(Uri.parse('$url/projects'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 401 || res.statusCode == 200) {
        return (ok: true, message: 'تم الاتصال بنجاح');
      }
      return (ok: false, message: 'الخادم رد برمز ${res.statusCode}');
    } catch (e) {
      return (ok: false, message: 'فشل الاتصال: ${e.toString()}');
    }
  }

  dynamic _handle(http.Response res) {
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final msg = data is Map ? (data['message'] ?? data['error']) : null;
    if (msg is List) throw Exception(msg.join(', '));
    throw Exception(msg ?? 'خطأ في الخادم (${res.statusCode})');
  }
}
