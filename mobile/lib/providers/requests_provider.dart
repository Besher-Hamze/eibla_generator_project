import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/request_model.dart';

class RequestsProvider extends ChangeNotifier {
  List<ProjectRequestModel> _myRequests = [];
  List<ProjectRequestModel> _pendingRequests = [];
  List<ProjectRequestModel> _doctorRequests = [];
  bool _loading = false;
  String? _error;

  List<ProjectRequestModel> get requests => _myRequests;
  List<ProjectRequestModel> get pendingRequests => _pendingRequests;
  List<ProjectRequestModel> get doctorRequests => _doctorRequests;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchMy(ApiClient api) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await api.get('/requests/my') as List;
      _myRequests = data.map((e) => ProjectRequestModel.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchPending(ApiClient api) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await api.get('/requests/pending') as List;
      _pendingRequests = data.map((e) => ProjectRequestModel.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchDoctor(ApiClient api) async {
    try {
      final data = await api.get('/requests/doctor') as List;
      _doctorRequests = data.map((e) => ProjectRequestModel.fromJson(e)).toList();
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> fetchDoctorDashboard(ApiClient api) async {
    _loading = true;
    notifyListeners();
    await fetchPending(api);
    await fetchDoctor(api);
    _loading = false;
    notifyListeners();
  }

  Future<bool> createRequest(ApiClient api, String projectId, {String? note}) async {
    try {
      await api.post('/requests', {
        'projectId': projectId,
        if (note != null) 'studentNote': note,
      });
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> approve(ApiClient api, String id, {int? maxStudents}) async {
    try {
      await api.patch('/requests/$id/approve', {
        if (maxStudents != null) 'maxStudents': maxStudents,
      });
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> reject(ApiClient api, String id, {String? reason}) async {
    try {
      await api.patch('/requests/$id/reject', {
        if (reason != null) 'reason': reason,
      });
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendFeedback(ApiClient api, String requestId, String message) async {
    try {
      await api.post('/feedback', {
        'projectRequestId': requestId,
        'message': message,
      });
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
