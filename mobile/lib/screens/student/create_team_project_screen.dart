import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';

class CreateTeamProjectScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const CreateTeamProjectScreen({super.key, this.existing});

  bool get isEdit => existing != null;

  @override
  State<CreateTeamProjectScreen> createState() => _CreateTeamProjectScreenState();
}

class _CreateTeamProjectScreenState extends State<CreateTeamProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _tech;
  late int _maxStudents;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _title = TextEditingController(text: p?['title']?.toString() ?? '');
    _desc = TextEditingController(text: p?['description']?.toString() ?? '');
    final techList = (p?['technologies'] as List?)?.map((e) => e.toString()).toList() ?? [];
    _tech = TextEditingController(text: techList.join(', '));
    _maxStudents = (p?['maxStudents'] as num?)?.toInt() ?? 3;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _tech.dispose();
    super.dispose();
  }

  Map<String, dynamic> _body() => {
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'technologies': _tech.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'maxStudents': _maxStudents,
      };

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final api = context.read<AuthProvider>().api;
    final tp = context.read<TeamProvider>();

    final ok = widget.isEdit
        ? await tp.updateProject(api, widget.existing!['_id'], _body())
        : await tp.createProject(api, _body());

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tp.error ?? 'فشل')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxAllowed = ApiConstants.maxTeamSize;
    final enrolled = (widget.existing?['enrolledCount'] as num?)?.toInt() ?? 1;
    final minStudents = enrolled > 2 ? enrolled : 2;
    final maxSelectable = maxAllowed < minStudents ? minStudents : maxAllowed;

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEdit ? 'تعديل مشروعي' : 'إنشاء مشروع')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.isEdit)
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('يمكنك إنشاء مشروع واحد فقط كقائد فريق. يمكنك تعديله لاحقاً.'),
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'عنوان المشروع', border: OutlineInputBorder()),
                validator: (v) => v != null && v.isNotEmpty ? null : 'مطلوب',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _desc,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'الوصف', border: OutlineInputBorder()),
                validator: (v) => v != null && v.isNotEmpty ? null : 'مطلوب',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tech,
                decoration: const InputDecoration(
                  labelText: 'التقنيات (مفصولة بفاصلة)',
                  hintText: 'Flutter, NestJS, MongoDB',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('عدد الطلاب في الفريق:'),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _maxStudents.clamp(minStudents, maxSelectable),
                    items: List.generate(maxSelectable - minStudents + 1, (i) => i + minStudents)
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (v) => setState(() => _maxStudents = v ?? minStudents),
                  ),
                  Text(' (حد أقصى $maxAllowed)', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.isEdit ? 'حفظ التعديلات' : 'إنشاء وبدء التجنيد'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
