import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notifications_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    await context.read<NotificationsProvider>().fetch(auth.api);
  }

  @override
  Widget build(BuildContext context) {
    final notif = context.watch<NotificationsProvider>();
    return Scaffold(
      body: notif.loading
          ? const Center(child: CircularProgressIndicator())
          : notif.items.isEmpty
              ? const Center(child: Text('لا توجد إشعارات'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: notif.items.length,
                    itemBuilder: (context, i) {
                      final n = notif.items[i];
                      return Card(
                        color: n.read ? null : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
                        child: ListTile(
                          title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(n.message),
                          leading: Icon(_icon(n.type), color: Theme.of(context).colorScheme.primary),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: notif.unread > 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                final auth = context.read<AuthProvider>();
                await context.read<NotificationsProvider>().markAllRead(auth.api);
              },
              label: Text('تعليم الكل (${notif.unread})'),
              icon: const Icon(Icons.done_all),
            )
          : null,
    );
  }

  IconData _icon(String type) => switch (type) {
        'approval' => Icons.check_circle_outline,
        'rejection' => Icons.cancel_outlined,
        'feedback' => Icons.feedback_outlined,
        _ => Icons.info_outline,
      };
}
