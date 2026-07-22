import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/team_provider.dart';
import '../../../providers/requests_provider.dart';
import '../../shared/project_review_screen.dart';

class DoctorHome extends StatefulWidget {
  const DoctorHome({super.key});

  @override
  State<DoctorHome> createState() => _DoctorHomeState();
}

class _DoctorHomeState extends State<DoctorHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final api = context.read<AuthProvider>().api;
    await context.read<TeamProvider>().fetchSupervisorPending(api);
    await context.read<RequestsProvider>().fetchDoctorDashboard(api);
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TeamProvider>();
    final pending = tp.supervisorPending;

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('طلبات الإشراف', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    pending.isEmpty ? 'لا توجد طلبات جديدة' : '${pending.length} طلب بانتظار ردك',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          if (pending.isEmpty)
            const SliverFillRemaining(child: Center(child: Text('لا توجد طلبات إشراف جديدة')))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _PendingCard(project: pending[i], onRefresh: _load),
                childCount: pending.length,
              ),
            ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final Map<String, dynamic> project;
  final Future<void> Function() onRefresh;

  const _PendingCard({required this.project, required this.onRefresh});

  Future<void> _open(BuildContext context) async {
    final projectId = (project['_id'] ?? project['id']).toString();
    final owner = project['ownerId'];
    final ownerName = owner is Map ? owner['name']?.toString() ?? '—' : '—';
    final members = (project['memberIds'] as List?) ?? [];

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectReviewScreen(
          mode: ProjectReviewMode.supervisor,
          projectId: projectId,
          requestLabel: 'طلب من $ownerName — ${members.length}/${project['maxStudents']} طلاب',
        ),
      ),
    );
    if (ok == true) onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final owner = project['ownerId'];
    final ownerName = owner is Map ? owner['name']?.toString() ?? '—' : '—';
    final members = (project['memberIds'] as List?) ?? [];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.pending_actions, color: Colors.orange.shade700),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project['title']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text('من: $ownerName', style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                    Text('${members.length}/${project['maxStudents']} طلاب', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('جديد', style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              Icon(Icons.chevron_left, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
