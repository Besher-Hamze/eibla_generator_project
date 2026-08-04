import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/server_config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ebla_logo.dart';
import '../../widgets/server_settings_panel.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _department = TextEditingController(text: 'هندسة المعلوماتية');
  final _studentId = TextEditingController();
  String _role = 'student';
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _department.dispose();
    _studentId.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!await ServerConfig.isConfigured()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى حفظ إعدادات الخادم أولاً')),
      );
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      role: _role,
      department: _department.text.trim(),
      studentId: _studentId.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال طلب التسجيل. سجّل دخولك لمتابعة حالة الموافقة.'),
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'فشل التسجيل')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const Center(child: EblaLogo(size: 72)),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'الاسم الكامل', border: OutlineInputBorder()),
                  validator: (v) => v != null && v.isNotEmpty ? null : 'مطلوب',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'البريد', border: OutlineInputBorder()),
                  validator: (v) => v != null && v.contains('@') ? null : 'بريد غير صالح',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة المرور', border: OutlineInputBorder()),
                  validator: (v) => v != null && v.length >= 6 ? null : '6 أحرف على الأقل',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _department,
                  decoration: const InputDecoration(labelText: 'القسم', border: OutlineInputBorder()),
                ),
                if (_role == 'student') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _studentId,
                    decoration: const InputDecoration(labelText: 'الرقم الجامعي', border: OutlineInputBorder()),
                  ),
                ],
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'student', label: Text('طالب')),
                    ButtonSegment(value: 'doctor', label: Text('دكتور')),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: auth.loading ? null : _register,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: auth.loading ? const CircularProgressIndicator(color: Colors.white) : const Text('تسجيل'),
                ),
                const SizedBox(height: 24),
                const ServerSettingsPanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
