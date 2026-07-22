import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';

class ServerConfig {
  static String? _cachedBaseUrl;

  static String buildBaseUrl(String host, String port) {
    final h = host.trim();
    final p = port.trim().isEmpty ? ApiConstants.defaultPort : port.trim();
    return 'http://$h:$p${ApiConstants.apiPath}';
  }

  static Future<bool> isConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString(StorageKeys.serverHost);
    return host != null && host.trim().isNotEmpty;
  }

  static Future<String> getBaseUrl() async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString(StorageKeys.serverHost);
    final port = prefs.getString(StorageKeys.serverPort) ?? ApiConstants.defaultPort;
    if (host == null || host.trim().isEmpty) {
      throw StateError('Server not configured');
    }
    _cachedBaseUrl = buildBaseUrl(host, port);
    return _cachedBaseUrl!;
  }

  static Future<({String host, String port})> getSaved() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      host: prefs.getString(StorageKeys.serverHost) ?? '',
      port: prefs.getString(StorageKeys.serverPort) ?? ApiConstants.defaultPort,
    );
  }

  static Future<void> save(String host, String port) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.serverHost, host.trim());
    await prefs.setString(StorageKeys.serverPort, port.trim());
    _cachedBaseUrl = buildBaseUrl(host, port);
  }

  static void clearCache() => _cachedBaseUrl = null;
}
