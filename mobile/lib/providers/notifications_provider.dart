import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/notification_model.dart';

class NotificationsProvider extends ChangeNotifier {
  List<NotificationModel> _items = [];
  int _unread = 0;
  bool _loading = false;

  List<NotificationModel> get items => _items;
  int get unread => _unread;
  bool get loading => _loading;

  Future<void> fetch(ApiClient api) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await api.get('/notifications') as List;
      _items = data.map((e) => NotificationModel.fromJson(e)).toList();
      _unread = await api.get('/notifications/unread-count') as int;
    } catch (_) {}
    _loading = false;
    notifyListeners();
  }

  Future<void> markAllRead(ApiClient api) async {
    await api.patch('/notifications/read-all');
    await fetch(api);
  }
}
