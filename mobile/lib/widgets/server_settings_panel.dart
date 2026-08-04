import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/server_config.dart';

/// إعدادات IP/Port — قابل للتضمين في شاشة تسجيل الدخول أو صفحة مستقلة.
class ServerSettingsPanel extends StatefulWidget {
  final bool initiallyExpanded;
  final VoidCallback? onSaved;

  const ServerSettingsPanel({
    super.key,
    this.initiallyExpanded = false,
    this.onSaved,
  });

  @override
  State<ServerSettingsPanel> createState() => _ServerSettingsPanelState();
}

class _ServerSettingsPanelState extends State<ServerSettingsPanel> {
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: ApiConstants.defaultPort);
  final _formKey = GlobalKey<FormState>();
  bool _testing = false;
  bool _saving = false;
  String? _testResult;
  bool? _testOk;
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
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

  String get _preview {
    final host = _hostCtrl.text.trim();
    if (host.isEmpty) return '—';
    return ServerConfig.buildBaseUrl(host, _portCtrl.text.trim());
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
    widget.onSaved?.call();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات الخادم')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.dns_outlined, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('إعدادات الخادم', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            _preview,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _hostCtrl,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      decoration: const InputDecoration(
                        labelText: 'عنوان IP أو Host',
                        hintText: '192.168.1.10',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.router_outlined),
                      ),
                      validator: (v) =>
                          v != null && v.trim().isNotEmpty ? null : 'أدخل عنوان IP',
                      onChanged: (_) => setState(() {
                        _testResult = null;
                        _testOk = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      decoration: const InputDecoration(
                        labelText: 'المنفذ (Port)',
                        hintText: '3000',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.settings_ethernet),
                      ),
                      validator: (v) =>
                          v != null && v.trim().isNotEmpty ? null : 'أدخل المنفذ',
                      onChanged: (_) => setState(() {
                        _testResult = null;
                        _testOk = null;
                      }),
                    ),
                    const SizedBox(height: 10),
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
                    if (_testResult != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            _testOk == true ? Icons.check_circle : Icons.error_outline,
                            color: _testOk == true ? Colors.green : Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_testResult!, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _testing ? null : _test,
                            icon: _testing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.wifi_find, size: 18),
                            label: const Text('اختبار'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.save, size: 18),
                            label: const Text('حفظ'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
