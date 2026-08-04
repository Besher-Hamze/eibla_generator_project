import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/server_config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ebla_logo.dart';
import '../../widgets/server_settings_panel.dart';
import 'auth_navigation.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final bool expandServerSettings;

  const LoginScreen({super.key, this.expandServerSettings = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'student@ebla.edu');
  final _password = TextEditingController(text: 'student123');
  final _formKey = GlobalKey<FormState>();
  bool _serverConfigured = true;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    final configured = await ServerConfig.isConfigured();
    if (mounted) setState(() => _serverConfigured = configured);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    if (!await ServerConfig.isConfigured()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى حفظ إعدادات الخادم أولاً')),
      );
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_email.text.trim(), _password.text);
    if (!mounted) return;
    if (ok) {
      navigateAfterAuth(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'فشل تسجيل الدخول')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل الدخول'),
        backgroundColor: Colors.transparent,
        foregroundColor: EblaColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: EblaLogo(size: 100, withWhiteRing: true)),
                const SizedBox(height: 24),
                Text('مرحباً بك', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: EblaColors.royalBlue)),
                const SizedBox(height: 8),
                Text('سجّل دخولك للمتابعة', style: const TextStyle(color: EblaColors.inkMuted)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) => v != null && v.contains('@') ? null : 'أدخل بريداً صالحاً',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != null && v.length >= 6 ? null : '6 أحرف على الأقل',
                ),
                const SizedBox(height: 8),
                Text(
                  'تجريبي: student@ebla.edu / student123 أو doctor@ebla.edu / doctor123',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: auth.loading ? null : _login,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: auth.loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('تسجيل الدخول'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('إنشاء حساب جديد'),
                ),
                const SizedBox(height: 24),
                ServerSettingsPanel(
                  initiallyExpanded: widget.expandServerSettings || !_serverConfigured,
                  onSaved: _checkServer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
