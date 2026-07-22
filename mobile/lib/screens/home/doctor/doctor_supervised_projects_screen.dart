import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/team_provider.dart';
import '../../shared/project_review_screen.dart';

/// مشاريع الإشراف — قائمة بسيطة
class DoctorSupervisedProjectsScreen extends StatefulWidget {
  const DoctorSupervisedProjectsScreen({super.key});

  @override
  State<DoctorSupervisedProjectsScreen> createState() => _DoctorSupervisedProjectsScreenState();
}

class _DoctorSupervisedProjectsScreenState extends State<DoctorSupervisedProjectsScreen> {
  String _statusFilter = 'all';
  String _search = '';

  static const _filters = [
    ('all', 'الكل'),
    ('pending_supervisor', 'بانتظار'),
    ('approved', 'موافق'),
    ('rejected', 'مرفوض'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await context.read<TeamProvider>().fetchSupervisorProjects(
          context.read<AuthProvider>().api,
          status: _statusFilter,
        );
  }

  List<Map<String, dynamic>> _items(TeamProvider tp) {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return tp.supervisorProjects;
    return tp.supervisorProjects.where((p) {
      final title = p['title']?.toString().toLowerCase() ?? '';
      final owner = p['ownerId'];
      final ownerName = owner is Map ? owner['name']?.toString().toLowerCase() ?? '' : '';
      return title.contains(q) || ownerName.contains(q);
    }).toList();
  }

  Future<void> _openProject(Map<String, dynamic> project) async {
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
          requestLabel: 'قائد الفريق: $ownerName • ${members.length}/${project['maxStudents']} طلاب',
        ),
      ),
    );
    if (ok == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TeamProvider>();
    final items = _items(tp);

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
                  Text('مشاريع الإشراف', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${items.length} مشروع', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'بحث بالعنوان أو قائد الفريق...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _search = ''))
                          : null,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((f) {
                        final selected = _statusFilter == f.$1;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: FilterChip(
                            label: Text(f.$2),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _statusFilter = f.$1);
                              _load();
                            },
                            selectedColor: EblaColors.primaryContainer,
                            checkmarkColor: EblaColors.royalBlue,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tp.loading && tp.supervisorProjects.isEmpty)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (items.isEmpty)
            const SliverFillRemaining(child: Center(child: Text('لا توجد مشاريع')))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _SupervisedListTile(project: items[i], onTap: () => _openProject(items[i])),
                childCount: items.length,
              ),
            ),
        ],
      ),
    );
  }
}

class _SupervisedListTile extends StatelessWidget {
  final Map<String, dynamic> project;
  final VoidCallback onTap;

  const _SupervisedListTile({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final owner = project['ownerId'];
    final ownerName = owner is Map ? owner['name']?.toString() ?? '—' : '—';
    final members = (project['memberIds'] as List?) ?? [];
    final status = project['status']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            project['title']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        ),
                        _StatusChip(status: status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('قائد الفريق: $ownerName', style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                    Text('${members.length}/${project['maxStudents']} طلاب', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'pending_supervisor' => ('بانتظار', Colors.orange),
      'approved' => ('موافق', Colors.teal),
      'rejected' => ('مرفوض', Colors.red),
      _ => (status, Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
