import 'package:flutter/foundation.dart';
import '../core/api_client.dart';

class UsersProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _doctors = [];
  List<Map<String, dynamic>> _students = [];
  bool _loading = false;

  List<Map<String, dynamic>> get doctors => _doctors;
  List<Map<String, dynamic>> get students => _students;
  bool get loading => _loading;

  Future<void> fetchDoctors(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/users/doctors') as List;
      _doctors = data.cast<Map<String, dynamic>>();
    } catch (_) {}
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchStudents(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/users/students') as List;
      _students = data.cast<Map<String, dynamic>>();
    } catch (_) {}
    _loading = false;
    notifyListeners();
  }
}
