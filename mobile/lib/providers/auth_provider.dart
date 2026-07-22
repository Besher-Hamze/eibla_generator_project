import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  UserModel? _user;
  String? _token;
  bool _loading = false;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoggedIn => _token != null && _user != null;
  bool get isApproved => _user?.isApproved ?? false;
  bool get loading => _loading;
  String? get error => _error;
  ApiClient get api => _api;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(StorageKeys.token);
    final userJson = prefs.getString(StorageKeys.user);
    if (_token != null && userJson != null) {
      _api.setToken(_token);
      _user = UserModel.fromJson(jsonDecode(userJson));
    } else if (_token != null) {
      _token = null;
      _api.setToken(null);
      await prefs.remove(StorageKeys.token);
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.post('/auth/login', {
        'email': email,
        'password': password,
      });
      await _saveSession(data['accessToken'], data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String department = '',
    String studentId = '',
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _api.post('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        'department': department,
        'studentId': studentId,
      });
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> refreshUser() async {
    if (_token == null) return false;
    try {
      final data = await _api.get('/auth/me') as Map<String, dynamic>;
      _user = UserModel.fromJson(data);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.user, jsonEncode(_user!.toJson()));
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveSession(String token, Map<String, dynamic> userJson) async {
    _token = token;
    _user = UserModel.fromJson(userJson);
    _api.setToken(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.token, token);
    await prefs.setString(StorageKeys.user, jsonEncode(_user!.toJson()));
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    _api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(StorageKeys.token);
    await prefs.remove(StorageKeys.user);
    notifyListeners();
  }
}
