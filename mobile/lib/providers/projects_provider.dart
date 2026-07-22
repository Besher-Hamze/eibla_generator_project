import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/project_model.dart';

class ProjectsProvider extends ChangeNotifier {
  List<ProjectModel> _projects = [];
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _aiSuggestions = [];

  List<ProjectModel> get projects => _projects;
  bool get loading => _loading;
  String? get error => _error;
  List<Map<String, dynamic>> get aiSuggestions => _aiSuggestions;

  Future<void> fetchProjects(ApiClient api, {String? status}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final path = status != null ? '/projects?status=$status' : '/projects';
      final data = await api.get(path) as List;
      _projects = data.map((e) => ProjectModel.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    _loading = false;
    notifyListeners();
  }

  Future<ProjectModel?> fetchOne(ApiClient api, String id) async {
    try {
      final data = await api.get('/projects/$id');
      return ProjectModel.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<bool> aiSuggest(ApiClient api, String topic) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.post('/projects/ai/suggest', {'topic': topic});
      _aiSuggestions = List<Map<String, dynamic>>.from(data['suggestions'] ?? []);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> aiChat(ApiClient api, String message) async {
    try {
      return await api.post('/ai/chat', {'message': message});
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }
}
