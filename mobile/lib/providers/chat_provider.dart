import 'package:flutter/foundation.dart';
import '../core/api_client.dart';

class ChatProvider extends ChangeNotifier {
  List<String> _models = [];
  String _selectedModel = 'qwen2.5:0.5b';
  bool _modelsLoading = false;

  List<String> get models => _models;
  String get selectedModel => _selectedModel;
  bool get modelsLoading => _modelsLoading;

  Future<void> loadModels(ApiClient api) async {
    _modelsLoading = true;
    notifyListeners();
    try {
      final data = await api.get('/ai/models') as Map<String, dynamic>;
      _models = List<String>.from(data['models'] ?? []);
      final def = data['default'] as String?;
      if (def != null && _models.contains(def)) _selectedModel = def;
      else if (_models.isNotEmpty) _selectedModel = _models.first;
    } catch (_) {
      _models = ['qwen2.5:0.5b', 'qwen2.5:3b', 'qwen2.5:7b'];
    }
    _modelsLoading = false;
    notifyListeners();
  }

  void setModel(String m) {
    _selectedModel = m;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> sendMessage(
    ApiClient api,
    String message,
    List<Map<String, String>> history,
  ) async {
    try {
      return await api.post('/ai/chat', {
        'message': message,
        'model': _selectedModel,
        'history': history,
      }) as Map<String, dynamic>;
    } catch (e) {
      return {'reply': '⚠️ ${e.toString().replaceFirst('Exception: ', '')}'};
    }
  }
}
