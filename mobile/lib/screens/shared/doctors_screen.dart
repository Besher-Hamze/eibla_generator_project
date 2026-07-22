import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/users_provider.dart';

class DoctorsScreen extends StatefulWidget {
  final bool selectMode;
  const DoctorsScreen({super.key, this.selectMode = false});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UsersProvider>().fetchDoctors(context.read<AuthProvider>().api);
    });
  }

  @override
  Widget build(BuildContext context) {
    final up = context.watch<UsersProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectMode ? 'اختر المشرف' : 'الدكاترة'),
      ),
      body: up.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: up.doctors.length,
              itemBuilder: (context, i) {
                final d = up.doctors[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.school),
                    ),
                    title: Text(d['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${d['department'] ?? ''}\n${d['email'] ?? ''}'),
                    isThreeLine: true,
                    trailing: widget.selectMode ? const Icon(Icons.check_circle_outline) : null,
                    onTap: widget.selectMode ? () => Navigator.pop(context, (d['_id'] ?? d['id']).toString()) : null,
                  ),
                );
              },
            ),
    );
  }
}
