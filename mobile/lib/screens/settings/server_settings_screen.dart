import 'package:flutter/material.dart';
import '../../widgets/ebla_logo.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/server_config.dart';
import '../auth/login_screen.dart';

class ServerSettingsScreen extends StatefulWidget {
  /// If true, back is disabled until saved (first launch).
  final bool required;

  const ServerSettingsScreen({super.key, this.required = false});

  @override
  State<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends State<ServerSettingsScreen> {
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: ApiConstants.defaultPort);
  final _formKey = GlobalKey<FormState>();
  bool _testing = false;
  bool _saving = false;
  String? _testResult;
  bool? _testOk;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await ServerConfig.getSaved();
    if (saved.host.isNotEmpty) {
      _hostCtrl.text = saved.host;
      _portCtrl.text = saved.port;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(String host) {
    setState(() {
      _hostCtrl.text = host;
      _testResult = null;
      _testOk = null;
    });
  }

  Future<void> _test() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _testResult = null;
      _testOk = null;
    });
    final result = await ApiClient.testConnection(
      _hostCtrl.text.trim(),
      _portCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = result.ok;
      _testResult = result.message;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await ServerConfig.save(_hostCtrl.text.trim(), _portCtrl.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);

    if (widget.required) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات الخادم')),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _hostCtrl.text.trim().isNotEmpty
        ? ServerConfig.buildBaseUrl(_hostCtrl.text.trim(), _portCtrl.text.trim())
        : '—';

    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الخادم'),
        automaticallyImplyLeading: !widget.required,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: EblaLogo(size: 80)),
                const SizedBox(height: 16),
                Text(
                  widget.required ? 'أدخل عنوان IP للخادم' : 'تعديل عنوان الخادم',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Backend NestJS على جهازك أو الشبكة المحلية',
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _hostCtrl,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  decoration: const InputDecoration(
                    labelText: 'عنوان IP أو Host',
                    hintText: '192.168.1.10',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.router_outlined),
                  ),
                  validator: (v) =>
                      v != null && v.trim().isNotEmpty ? null : 'أدخل عنوان IP',
                  onChanged: (_) => setState(() {
                    _testResult = null;
                    _testOk = null;
                  }),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _portCtrl,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  decoration: const InputDecoration(
                    labelText: 'المنفذ (Port)',
                    hintText: '3000',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.settings_ethernet),
                  ),
                  validator: (v) =>
                      v != null && v.trim().isNotEmpty ? null : 'أدخل المنفذ',
                  onChanged: (_) => setState(() {
                    _testResult = null;
                    _testOk = null;
                  }),
                ),
                const SizedBox(height: 16),
                Text('اختصارات:', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[700])),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.phone_android, size: 18),
                      label: const Text('Emulator'),
                      onPressed: () => _applyPreset(ApiConstants.emulatorHost),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.computer, size: 18),
                      label: const Text('Localhost'),
                      onPressed: () => _applyPreset(ApiConstants.localhostHost),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الرابط الكامل:', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                      const SizedBox(height: 4),
                      Text(preview, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                if (_testResult != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        _testOk == true ? Icons.check_circle : Icons.error_outline,
                        color: _testOk == true ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_testResult!)),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _testing ? null : _test,
                  icon: _testing
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_find),
                  label: const Text('اختبار الاتصال'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save),
                  label: Text(widget.required ? 'حفظ ومتابعة' : 'حفظ'),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 16),
                Text(
                  '• Emulator Android: 10.0.2.2\n• جهاز حقيقي: IP الكمبيوتر على Wi‑Fi\n• تأكد أن Backend يعمل: npm run start:dev',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600], height: 1.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
