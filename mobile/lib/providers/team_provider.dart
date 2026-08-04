import 'package:flutter/foundation.dart';
import '../core/api_client.dart';

class TeamProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _myProjects = [];
  List<Map<String, dynamic>> _joined = [];
  List<Map<String, dynamic>> _invitations = [];
  List<Map<String, dynamic>> _supervisorPending = [];
  List<Map<String, dynamic>> _supervisorHandled = [];
  List<Map<String, dynamic>> _supervisorProjects = [];
  bool _loading = false;
  String? _error;

  List<Map<String, dynamic>> get myProjects => _myProjects;
  List<Map<String, dynamic>> get joined => _joined;
  List<Map<String, dynamic>> get invitations => _invitations;
  List<Map<String, dynamic>> get supervisorPending => _supervisorPending;
  List<Map<String, dynamic>> get supervisorHandled => _supervisorHandled;
  List<Map<String, dynamic>> get supervisorProjects => _supervisorProjects;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchMy(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/team-projects/my') as List;
      _myProjects = data.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchJoined(ApiClient api) async {
    try {
      final data = await api.get('/team-projects/joined') as List;
      _joined = data.cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchInvitations(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/team-projects/invitations/received') as List;
      _invitations = data.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<bool> createProject(ApiClient api, Map<String, dynamic> body) async {
    try {
      await api.post('/team-projects', body);
      await fetchMy(api);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProject(ApiClient api, String id, Map<String, dynamic> body) async {
    try {
      await api.patch('/team-projects/$id', body);
      await fetchMy(api);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> getDetail(ApiClient api, String id) async {
    try {
      return await api.get('/team-projects/$id') as Map<String, dynamic>;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<int?> inviteStudents(ApiClient api, String projectId, List<String> ids, {String? msg}) async {
    try {
      final result = await api.post('/team-projects/$projectId/invite', {
        'studentIds': ids,
        if (msg != null) 'message': msg,
      }) as Map<String, dynamic>;
      return result['sent'] as int?;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<bool> submitSupervisor(ApiClient api, String projectId, String doctorId) async {
    try {
      await api.post('/team-projects/$projectId/submit-supervisor', {'doctorId': doctorId});
      await fetchMy(api);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> respondInvite(ApiClient api, String id, bool accept) async {
    try {
      await api.patch('/team-projects/invitations/$id/${accept ? 'accept' : 'reject'}');
      await fetchInvitations(api);
      if (accept) await fetchJoined(api);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchSupervisorPending(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/team-projects/supervisor/pending') as List;
      _supervisorPending = data.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchSupervisorProjects(ApiClient api, {String status = 'all'}) async {
    _loading = true;
    notifyListeners();
    try {
      final query = status == 'all' ? '' : '?status=$status';
      final data = await api.get('/team-projects/supervisor/projects$query') as List;
      _supervisorProjects = data.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> fetchSupervisorHandled(ApiClient api) async {
    try {
      final data = await api.get('/team-projects/supervisor/handled') as List;
      _supervisorHandled = data.cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> supervisorDecision(ApiClient api, String projectId, bool approve, {String? reason}) async {
    try {
      await api.patch(
        '/team-projects/$projectId/supervisor/${approve ? 'approve' : 'reject'}',
        approve ? null : {'reason': reason ?? ''},
      );
      await fetchSupervisorPending(api);
      await fetchSupervisorHandled(api);
      await fetchSupervisorProjects(api);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
