import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../models/project_model.dart';
import 'project_detail_screen.dart';
import 'my_requests_screen.dart';

/// مرجع المشاريع — للطلاب والدكاترة
class ReferenceProjectsScreen extends StatefulWidget {
  final bool showStudentActions;

  const ReferenceProjectsScreen({super.key, this.showStudentActions = false});

  @override
  State<ReferenceProjectsScreen> createState() => _ReferenceProjectsScreenState();
}

class _ReferenceProjectsScreenState extends State<ReferenceProjectsScreen> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await context.read<ProjectsProvider>().fetchProjects(context.read<AuthProvider>().api);
  }

  List<ProjectModel> _filtered(ProjectsProvider pp) {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return pp.projects;
    return pp.projects.where((p) {
      return p.title.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.technologies.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pp = context.watch<ProjectsProvider>();
    final items = _filtered(pp);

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
                  Text(
                    'مرجع المشاريع',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${items.length} مشروع مرجعي',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'بحث...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _search = ''))
                          : null,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                  if (widget.showStudentActions) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const MyRequestsScreen()),
                            ),
                            icon: const Icon(Icons.list_alt),
                            label: const Text('طلباتي'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _showAiSuggest(context),
                            icon: const Icon(Icons.auto_awesome),
                            label: const Text('اقتراح AI'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (pp.loading && pp.projects.isEmpty)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (pp.error != null)
            SliverFillRemaining(child: Center(child: Text(pp.error!)))
          else if (items.isEmpty)
            const SliverFillRemaining(child: Center(child: Text('لا توجد مشاريع')))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _ReferenceCard(project: items[i]),
                childCount: items.length,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showAiSuggest(BuildContext context) async {
    final topicCtrl = TextEditingController(text: 'الذكاء الاصطناعي');
    final topic = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اقتراح مشاريع'),
        content: TextField(
          controller: topicCtrl,
          decoration: const InputDecoration(labelText: 'المجال أو الموضوع'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, topicCtrl.text), child: const Text('اقترح')),
        ],
      ),
    );
    topicCtrl.dispose();
    if (topic == null || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final ok = await context.read<ProjectsProvider>().aiSuggest(auth.api, topic);
    if (!context.mounted || !ok) return;

    final suggestions = context.read<ProjectsProvider>().aiSuggestions;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: [
            Text('اقتراحات AI', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...suggestions.map(
              (s) => Card(
                child: ListTile(
                  title: Text(s['title'] ?? ''),
                  subtitle: Text(s['description'] ?? ''),
                  isThreeLine: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferenceCard extends StatelessWidget {
  final ProjectModel project;
  const _ReferenceCard({required this.project});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: project.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      project.title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  _StatusChip(status: project.status),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_left, color: Colors.grey[400]),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                project.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[700], height: 1.4),
              ),
              if (project.technologies.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: project.technologies
                      .take(4)
                      .map((t) => Chip(
                            label: Text(t, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: EblaColors.primaryContainer,
                          ))
                      .toList(),
                ),
              ],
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
      'available' => ('متاح', Colors.green),
      'locked' => ('مقفول', Colors.orange),
      'recruiting' => ('تجنيد', EblaColors.royalBlue),
      'pending_supervisor' => ('بانتظار', Colors.amber),
      'approved' => ('موافق', Colors.teal),
      'rejected' => ('مرفوض', Colors.red),
      'completed' => ('مكتمل', Colors.grey),
      _ => (status, Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
