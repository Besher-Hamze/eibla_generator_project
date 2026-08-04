import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../shared/project_review_screen.dart';

class InvitationsScreen extends StatefulWidget {
  const InvitationsScreen({super.key});

  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final api = context.read<AuthProvider>().api;
    final tp = context.read<TeamProvider>();
    await tp.fetchJoined(api);
    await tp.fetchInvitations(api);
  }

  bool _isActiveTeam(String? status) {
    return status == 'recruiting' ||
        status == 'pending_supervisor' ||
        status == 'approved';
  }

  String _projectId(dynamic projectField) {
    if (projectField is Map) {
      return (projectField['_id'] ?? projectField['id']).toString();
    }
    return projectField?.toString() ?? '';
  }

  Future<void> _openInvitation(Map<String, dynamic> inv) async {
    final project = inv['projectId'];
    final from = inv['fromUserId'];
    final projectId = _projectId(project);
    final invitationId = (inv['_id'] ?? inv['id']).toString();
    final fromName = from is Map ? from['name']?.toString() ?? '—' : '—';
    final title = project is Map ? project['title']?.toString() ?? 'مشروع' : 'مشروع';

    if (projectId.isEmpty) return;

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectReviewScreen(
          mode: ProjectReviewMode.invitation,
          projectId: projectId,
          invitationId: invitationId,
          requestLabel: 'دعوة من $fromName للانضمام إلى «$title»',
        ),
      ),
    );
    if (ok == true && mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TeamProvider>();
    final inJoinedTeam = tp.joined.any((p) => _isActiveTeam(p['status']?.toString()));

    return Scaffold(
      body: tp.loading && tp.invitations.isEmpty && !inJoinedTeam
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: inJoinedTeam
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
                          child: const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'أنت عضو في مشروع فريق نشط.\nلا يمكنك استلام دعوات جديدة أو إنشاء مشروع آخر.',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...tp.joined.where((p) => _isActiveTeam(p['status']?.toString())).map(
                              (p) => ListTile(
                                leading: const Icon(Icons.groups),
                                title: Text(p['title']?.toString() ?? 'مشروع'),
                                subtitle: const Text('عضو في الفريق'),
                              ),
                            ),
                      ],
                    )
                  : tp.invitations.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 200),
                            Center(child: Text('لا توجد دعوات')),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: tp.invitations.length,
                          itemBuilder: (context, i) {
                            final inv = tp.invitations[i];
                            final project = inv['projectId'];
                            final from = inv['fromUserId'];
                            final title = project is Map ? project['title'] : 'مشروع';
                            final fromName = from is Map ? from['name'] : '—';
                            final desc = project is Map ? project['description']?.toString() ?? '' : '';
                            final max = project is Map ? project['maxStudents'] : null;
                            final enrolled = project is Map ? project['enrolledCount'] : null;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _openInvitation(inv),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              title ?? '',
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                            ),
                                          ),
                                          const Icon(Icons.chevron_left),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text('من: $fromName'),
                                      if (desc.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          desc,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: Colors.grey[700], fontSize: 13),
                                        ),
                                      ],
                                      if (max != null) ...[
                                        const SizedBox(height: 6),
                                        Text('$enrolled/$max طلاب', style: const TextStyle(fontSize: 13)),
                                      ],
                                      const SizedBox(height: 8),
                                      Text(
                                        'اضغط لعرض التفاصيل وقبول أو رفض الدعوة',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
    );
  }
}
