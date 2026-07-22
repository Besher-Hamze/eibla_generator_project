import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/server_config.dart';
import '../providers/auth_provider.dart';
import '../widgets/ebla_logo.dart';
import 'auth/login_screen.dart';
import 'auth/account_status_screen.dart';
import 'home/home_shell.dart';
import 'settings/server_settings_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final configured = await ServerConfig.isConfigured();
    if (!mounted) return;
    if (!configured) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ServerSettingsScreen(required: true)),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    await auth.init();
    if (!mounted) return;
    if (!auth.isLoggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    if (auth.isApproved) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AccountStatusScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [EblaColors.royalBlue, EblaColors.royalBlueDark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EblaLogo(size: 140, withWhiteRing: true),
            const SizedBox(height: 28),
            Text(
              'جامعة إيبلا الخاصة',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: EblaColors.white,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'نظام أتمتة مشاريع التخرج',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: EblaColors.white.withValues(alpha: 0.85),
                  ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: EblaColors.white),
          ],
        ),
      ),
    );
  }
}
