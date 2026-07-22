import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/requests_provider.dart';
import '../../models/request_model.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>();
      await context.read<RequestsProvider>().fetchMy(auth.api);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<RequestsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('طلباتي')),
      body: rp.loading
          ? const Center(child: CircularProgressIndicator())
          : rp.requests.isEmpty
              ? const Center(child: Text('لا توجد طلبات'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: rp.requests.length,
                  itemBuilder: (context, i) => _Tile(request: rp.requests[i]),
                ),
    );
  }
}

class _Tile extends StatelessWidget {
  final ProjectRequestModel request;
  const _Tile({required this.request});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(request.project?.title ?? 'مشروع'),
        subtitle: Text('الحالة: ${_ar(request.status)}'),
        trailing: Icon(
          request.status == 'approved' ? Icons.check_circle : Icons.hourglass_empty,
          color: request.status == 'approved' ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  String _ar(String s) => switch (s) {
        'pending' => 'قيد المراجعة',
        'approved' => 'مقبول',
        'rejected' => 'مرفوض',
        _ => s,
      };
}
