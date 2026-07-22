import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../utils/member_display.dart';

enum ProjectReviewMode { supervisor, invitation }

/// عرض تفاصيل المشروع قبل قبول/رفض طلب (دكتور أو دعوة طالب)
class ProjectReviewScreen extends StatefulWidget {
  final ProjectReviewMode mode;
  final String projectId;
  final String? invitationId;
  final String? requestLabel;

  const ProjectReviewScreen({
    super.key,
    required this.mode,
    required this.projectId,
    this.invitationId,
    this.requestLabel,
  });

  @override
  State<ProjectReviewScreen> createState() => _ProjectReviewScreenState();
}

class _ProjectReviewScreenState extends State<ProjectReviewScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AuthProvider>().api;
    final d = await context.read<TeamProvider>().getDetail(api, widget.projectId);
    if (mounted) setState(() {
      _detail = d;
      _loading = false;
    });
  }

  Future<void> _decide(bool approve) async {
    String? reason;
    if (!approve) {
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) {
          final c = TextEditingController();
          return AlertDialog(
            title: Text(widget.mode == ProjectReviewMode.supervisor ? 'سبب الرفض' : 'رفض الدعوة'),
            content: TextField(
              controller: c,
              decoration: const InputDecoration(
                hintText: 'اختياري — اذكر السبب',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('رفض')),
            ],
          );
        },
      );
      if (reason == null) return;
    }

    setState(() => _processing = true);
    final api = context.read<AuthProvider>().api;
    final tp = context.read<TeamProvider>();
    bool ok = false;

    if (widget.mode == ProjectReviewMode.supervisor) {
      ok = await tp.supervisorDecision(api, widget.projectId, approve, reason: reason);
    } else if (widget.invitationId != null) {
      ok = await tp.respondInvite(api, widget.invitationId!, approve);
    }

    if (!mounted) return;
    setState(() => _processing = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(approve ? 'تم القبول' : 'تم الرفض')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tp.error ?? 'فشلت العملية')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الطلب')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_detail == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الطلب')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذّر تحميل المشروع'),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
            ],
          ),
        ),
      );
    }

    final project = _detail!['project'] as Map<String, dynamic>;
    final members = (project['memberIds'] as List?) ?? [];
    final owner = project['ownerId'];
    final ownerName = owner is Map ? owner['name']?.toString() ?? '—' : '—';
    final ownerEmail = owner is Map ? owner['email']?.toString() ?? '' : '';
    final status = project['status']?.toString() ?? '';
    final max = project['maxStudents'] ?? 0;
    final techs = (project['technologies'] as List?) ?? [];

    final showActions = widget.mode == ProjectReviewMode.invitation ||
        (widget.mode == ProjectReviewMode.supervisor && status == 'pending_supervisor');

    final title = widget.mode == ProjectReviewMode.supervisor
        ? (status == 'pending_supervisor' ? 'طلب إشراف' : 'تفاصيل المشروع')
        : 'دعوة للانضمام';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      bottomNavigationBar: showActions
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _processing ? null : () => _decide(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                        ),
                        child: const Text('رفض'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _processing ? null : () => _decide(true),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: _processing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(widget.mode == ProjectReviewMode.supervisor ? 'موافقة' : 'قبول'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.requestLabel != null) ...[
            Text(
              widget.requestLabel!,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: Chip(
              label: Text(_statusAr(status), style: const TextStyle(fontWeight: FontWeight.w600)),
              backgroundColor: EblaColors.primaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            project['title']?.toString() ?? '',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: EblaColors.royalBlue,
                ),
          ),
          const SizedBox(height: 8),
          Text('${members.length}/$max طلاب', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
          Text('الوصف', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(project['description']?.toString() ?? '—'),
          if (techs.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('التقنيات', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: techs.map((t) => Chip(label: Text('$t'))).toList(),
            ),
          ],
          const Divider(height: 36),
          Text('قائد الفريق', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: EblaColors.primaryContainer,
              child: const Icon(Icons.person, color: EblaColors.royalBlue),
            ),
            title: Text(ownerName, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: ownerEmail.isNotEmpty ? Text(ownerEmail) : null,
          ),
          const Divider(height: 24),
          Text('أعضاء الفريق', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          ...members.map((m) {
            final sub = MemberDisplay.subtitle(m);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(MemberDisplay.name(m)),
              subtitle: sub.isNotEmpty ? Text(sub) : null,
            );
          }),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  String _statusAr(String s) => switch (s) {
        'recruiting' => 'تجنيد الفريق',
        'pending_supervisor' => 'بانتظار موافقة المشرف',
        'approved' => 'موافق عليه',
        'rejected' => 'مرفوض',
        _ => s,
      };
}
