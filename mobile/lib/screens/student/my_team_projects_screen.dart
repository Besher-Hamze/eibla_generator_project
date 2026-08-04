import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/project_pdf_exporter.dart';
import 'create_team_project_screen.dart';
import 'team_project_detail_screen.dart';

class MyTeamProjectsScreen extends StatefulWidget {
  const MyTeamProjectsScreen({super.key});

  @override
  State<MyTeamProjectsScreen> createState() => MyTeamProjectsScreenState();
}

class MyTeamProjectsScreenState extends State<MyTeamProjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> reload() async {
    final api = context.read<AuthProvider>().api;
    await context.read<TeamProvider>().fetchMy(api);
    await context.read<TeamProvider>().fetchJoined(api);
  }

  Future<void> _exportPdf(Map<String, dynamic> project) async {
    final api = context.read<AuthProvider>().api;
    final detail = await context.read<TeamProvider>().getDetail(api, project['_id']);
    if (!mounted) return;
    final p = detail?['project'] as Map<String, dynamic>? ?? project;
    final members = ((p['memberIds'] as List?) ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final supervisor = p['supervisorId'] is Map ? p['supervisorId'] as Map<String, dynamic> : null;

    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('مشاركة PDF'),
              onTap: () async {
                Navigator.pop(ctx);
                await ProjectPdfExporter.sharePdf(project: p, members: members, supervisor: supervisor);
              },
            ),
            ListTile(
              leading: const Icon(Icons.save),
              title: const Text('حفظ وفتح PDF'),
              onTap: () async {
                Navigator.pop(ctx);
                await ProjectPdfExporter.saveAndOpen(project: p, members: members, supervisor: supervisor);
              },
            ),
          ],
        ),
      ),
    );
  }

  bool _isActiveTeam(String? status) {
    return status == 'recruiting' ||
        status == 'pending_supervisor' ||
        status == 'approved';
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TeamProvider>();
    final myProject = tp.myProjects.isNotEmpty ? tp.myProjects.first : null;
    final hasProject = myProject != null;
    final inJoinedTeam = tp.joined.any((p) => _isActiveTeam(p['status']?.toString()));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: reload,
        child: tp.loading && tp.myProjects.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text('مشروعي', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    hasProject
                        ? 'مشروع واحد كحد أقصى — يمكنك تعديله'
                        : inJoinedTeam
                            ? 'أنت عضو في مشروع فريق — لا يمكنك إنشاء مشروع جديد'
                            : 'لم تنشئ مشروعاً بعد',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  if (!hasProject && !inJoinedTeam)
                    FilledButton.icon(
                      onPressed: () async {
                        final ok = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(builder: (_) => const CreateTeamProjectScreen()),
                        );
                        if (ok == true) reload();
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('إنشاء مشروعي'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    )
                  else if (myProject != null) ...[
                    _ProjectCard(
                      project: myProject,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TeamProjectDetailScreen(
                            projectId: myProject['_id'],
                            isOwner: true,
                          ),
                        ),
                      ).then((_) => reload()),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final ok = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CreateTeamProjectScreen(existing: myProject),
                                ),
                              );
                              if (ok == true) reload();
                            },
                            icon: const Icon(Icons.edit),
                            label: const Text('تعديل'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _exportPdf(myProject),
                            icon: const Icon(Icons.picture_as_pdf),
                            label: const Text('PDF'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (tp.error != null) ...[
                    const SizedBox(height: 12),
                    Text(tp.error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ],
                  if (tp.joined.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('مشاريع انضممت إليها', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    ...tp.joined.map(
                      (p) => _ProjectCard(
                        project: p,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamProjectDetailScreen(projectId: p['_id'], isOwner: false),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Map<String, dynamic> project;
  final VoidCallback onTap;
  const _ProjectCard({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = project['title'] ?? '';
    final status = project['status'] ?? '';
    final enrolled = project['enrolledCount'] ?? 0;
    final max = project['maxStudents'] ?? 0;

    return Card(
      elevation: 2,
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${statusAr(status)} • $enrolled/$max طلاب'),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }

  String statusAr(String s) => switch (s) {
        'recruiting' => 'تجنيد الفريق',
        'pending_supervisor' => 'بانتظار المشرف',
        'approved' => 'موافق عليه',
        'rejected' => 'مرفوض',
        _ => s,
      };
}
