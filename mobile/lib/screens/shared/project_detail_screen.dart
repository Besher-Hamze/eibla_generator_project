import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../providers/requests_provider.dart';
import '../../models/project_model.dart';

class ProjectDetailScreen extends StatefulWidget {
  final String projectId;
  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  ProjectModel? _project;
  bool _loading = true;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final p = await context.read<ProjectsProvider>().fetchOne(auth.api, widget.projectId);
    setState(() {
      _project = p;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    final auth = context.read<AuthProvider>();
    final ok = await context.read<RequestsProvider>().createRequest(
          auth.api,
          widget.projectId,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'تم إرسال الطلب للمشرف' : context.read<RequestsProvider>().error ?? 'فشل')),
    );
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل المشروع')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _project == null
              ? const Center(child: Text('المشروع غير موجود'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(_project!.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Text(_project!.description),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        children: _project!.technologies.map((t) => Chip(label: Text(t))).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text('الحالة: ${_project!.status} | الطلاب: ${_project!.enrolledCount}/${_project!.maxStudents}'),
                      if (_project!.isAvailable && context.read<AuthProvider>().user!.isStudent) ...[
                        const SizedBox(height: 24),
                        TextField(
                          controller: _noteCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'ملاحظة للمشرف (اختياري)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _request,
                          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: const Text('إرسال طلب للمشرف'),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
