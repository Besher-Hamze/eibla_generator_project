import 'package:flutter/material.dart';
import '../../widgets/ebla_logo.dart';
import '../../widgets/server_settings_panel.dart';
import '../auth/login_screen.dart';

class ServerSettingsScreen extends StatelessWidget {
  /// If true, back is disabled until saved (first launch).
  final bool required;

  const ServerSettingsScreen({super.key, this.required = false});

  void _onSaved(BuildContext context) {
    if (required) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الخادم'),
        automaticallyImplyLeading: !required,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: EblaLogo(size: 80)),
              const SizedBox(height: 16),
              Text(
                required ? 'أدخل عنوان IP للخادم' : 'تعديل عنوان الخادم',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Backend NestJS على جهازك أو الشبكة المحلية',
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ServerSettingsPanel(
                initiallyExpanded: true,
                onSaved: () {
                  if (required) {
                    _onSaved(context);
                  } else {
                    Navigator.pop(context, true);
                  }
                },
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
    );
  }
}
