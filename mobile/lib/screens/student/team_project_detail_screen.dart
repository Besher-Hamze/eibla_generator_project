import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/member_display.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/users_provider.dart';
import '../../services/project_pdf_exporter.dart';
import 'create_team_project_screen.dart';
import '../shared/doctors_screen.dart';

class TeamProjectDetailScreen extends StatefulWidget {
  final String projectId;
  final bool isOwner;
  const TeamProjectDetailScreen({super.key, required this.projectId, required this.isOwner});

  @override
  State<TeamProjectDetailScreen> createState() => _TeamProjectDetailScreenState();
}

class _TeamProjectDetailScreenState extends State<TeamProjectDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  bool _inviting = false;
  final Set<String> _selectedStudents = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AuthProvider>().api;
    final d = await context.read<TeamProvider>().getDetail(api, widget.projectId);
    await context.read<UsersProvider>().fetchStudents(api);
    if (mounted) setState(() { _detail = d; _loading = false; });
  }

  Future<void> _invite() async {
    if (_selectedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر طالباً واحداً على الأقل')),
      );
      return;
    }

    final project = _detail!['project'] as Map<String, dynamic>;
    final members = (project['memberIds'] as List?) ?? [];
    final max = project['maxStudents'] ?? 0;
    final slotsLeft = max - members.length;

    if (_selectedStudents.length > slotsLeft) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('يمكنك دعوة $slotsLeft طالب فقط')),
      );
      return;
    }

    setState(() => _inviting = true);
    final api = context.read<AuthProvider>().api;
    final sent = await context.read<TeamProvider>().inviteStudents(
          api,
          widget.projectId,
          _selectedStudents.toList(),
        );
    if (!mounted) return;
    setState(() => _inviting = false);

    if (sent != null && sent > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم إرسال $sent دعوة')),
      );
      _selectedStudents.clear();
      _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<TeamProvider>().error ?? 'فشل إرسال الدعوات')),
      );
    }
  }

  Future<void> _submitSupervisor() async {
    final doctorId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const DoctorsScreen(selectMode: true)),
    );
    if (doctorId == null || !mounted) return;
    final api = context.read<AuthProvider>().api;
    final ok = await context.read<TeamProvider>().submitSupervisor(api, widget.projectId, doctorId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم إرسال الطلب للمشرف' : context.read<TeamProvider>().error ?? 'فشل')));
    if (ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    if (_detail == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('خطأ')));

    final project = _detail!['project'] as Map<String, dynamic>;
    final invitations = (_detail!['invitations'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final members = (project['memberIds'] as List?) ?? [];
    final status = project['status'] ?? '';
    final max = project['maxStudents'] ?? 0;
    final memberCount = members.length;
    final isFull = memberCount >= max;
    final slotsLeft = max - memberCount;
    final canInvite = widget.isOwner && status == 'recruiting' && !isFull;
    final canSubmit = widget.isOwner && (status == 'recruiting' || status == 'rejected') && isFull;
    final students = context.watch<UsersProvider>().students;

    final pendingInviteIds = invitations
        .where((inv) => inv['status'] == 'pending')
        .map((inv) => MemberDisplay.id(inv['toUserId']))
        .where((id) => id.isNotEmpty)
        .toSet();

    final canEdit = widget.isOwner && (status == 'recruiting' || status == 'rejected');
    final supervisor = project['supervisorId'] is Map ? project['supervisorId'] as Map<String, dynamic> : null;
    final memberMaps = members.whereType<Map<String, dynamic>>().toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(project['title'] ?? 'المشروع'),
        actions: [
          IconButton(
            tooltip: 'تصدير PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () => ProjectPdfExporter.sharePdf(
              project: project,
              members: memberMaps,
              supervisor: supervisor,
            ),
          ),
          if (canEdit)
            IconButton(
              tooltip: 'تعديل',
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => CreateTeamProjectScreen(existing: project)),
                );
                if (ok == true) _load();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoChip(label: statusAr(status)),
          Text('$memberCount/$max طلاب', style: Theme.of(context).textTheme.titleMedium),
          if (!isFull && widget.isOwner && status == 'recruiting')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'متبقي $slotsLeft ${slotsLeft == 1 ? 'مقعد' : 'مقاعد'} لإكمال الفريق',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ),
          if (isFull && status == 'recruiting')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'الفريق مكتمل — يمكنك إرسال الطلب للدكتور',
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          const SizedBox(height: 12),
          Text(project['description'] ?? ''),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            children: ((project['technologies'] as List?) ?? []).map((t) => Chip(label: Text('$t'))).toList(),
          ),
          const Divider(height: 32),
          Text('أعضاء الفريق', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ...members.map((m) {
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(MemberDisplay.name(m, lookup: students)),
              subtitle: Text(MemberDisplay.subtitle(m, lookup: students)),
            );
          }),
          if (invitations.isNotEmpty) ...[
            const Divider(height: 32),
            Text('الدعوات المرسلة', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ...invitations.map((inv) {
              final to = inv['toUserId'];
              final name = to is Map ? to['name'] : '—';
              return ListTile(title: Text(name ?? '—'), trailing: Text(inv['status'] ?? ''));
            }),
          ],
          if (canInvite) ...[
            const Divider(height: 32),
            Text('دعوة طلاب', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ...students.map((s) {
              final id = (s['_id'] ?? s['id']).toString();
              final memberIds = members.map((m) => MemberDisplay.id(m)).toSet();
              if (memberIds.contains(id)) return const SizedBox.shrink();
              if (pendingInviteIds.contains(id)) {
                return ListTile(
                  leading: const Icon(Icons.hourglass_top, color: Colors.orange),
                  title: Text(s['name'] ?? ''),
                  subtitle: const Text('دعوة مرسلة — بانتظار الرد'),
                );
              }
              return CheckboxListTile(
                value: _selectedStudents.contains(id),
                title: Text(s['name'] ?? ''),
                subtitle: Text(s['studentId'] ?? s['email'] ?? ''),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    if (_selectedStudents.length >= slotsLeft) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('يمكنك اختيار $slotsLeft طالب فقط')),
                      );
                      return;
                    }
                    _selectedStudents.add(id);
                  } else {
                    _selectedStudents.remove(id);
                  }
                }),
              );
            }),
            FilledButton.icon(
              onPressed: (_inviting || _selectedStudents.isEmpty) ? null : _invite,
              icon: _inviting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send),
              label: Text(_selectedStudents.isEmpty ? 'اختر طلاباً للدعوة' : 'إرسال الدعوات (${_selectedStudents.length})'),
            ),
          ],
          if (canSubmit) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitSupervisor,
              icon: const Icon(Icons.school),
              label: const Text('إرسال طلب الإشراف للدكتور'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
          if (status == 'pending_supervisor')
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Card(
                color: Colors.orange.shade50,
                child: const ListTile(
                  leading: Icon(Icons.hourglass_top, color: Colors.orange),
                  title: Text('بانتظار موافقة المشرف'),
                ),
              ),
            ),
        ],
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

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip({required this.label});
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Chip(label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
    );
  }
}
