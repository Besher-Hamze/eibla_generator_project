import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ebla_logo.dart';
import '../home/home_shell.dart';
import '../auth/login_screen.dart';

/// شاشة انتظار/رفض موافقة الحساب
class AccountStatusScreen extends StatefulWidget {
  const AccountStatusScreen({super.key});

  @override
  State<AccountStatusScreen> createState() => _AccountStatusScreenState();
}

class _AccountStatusScreenState extends State<AccountStatusScreen> {
  bool _refreshing = false;

  Future<void> _checkStatus() async {
    setState(() => _refreshing = true);
    await context.read<AuthProvider>().refreshUser();
    if (!mounted) return;
    setState(() => _refreshing = false);

    final auth = context.read<AuthProvider>();
    if (auth.isApproved) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final isPending = user.isPending;
    final isRejected = user.isRejected;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const EblaLogo(size: 100, withWhiteRing: true),
              const SizedBox(height: 28),
              Icon(
                isPending ? Icons.hourglass_top_rounded : Icons.cancel_outlined,
                size: 56,
                color: isPending ? Colors.orange : Colors.red.shade400,
              ),
              const SizedBox(height: 20),
              Text(
                isPending ? 'بانتظار موافقة الإدارة' : 'تم رفض طلب التسجيل',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: EblaColors.royalBlue,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                isPending
                    ? 'مرحباً ${user.name}،\nتم استلام طلب تسجيلك. سيتم إعلامك عند الموافقة أو الرفض.'
                    : 'عذراً ${user.name}،\nلم تتم الموافقة على طلب تسجيلك. تواصل مع الإدارة للمزيد.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: EblaColors.inkMuted, height: 1.6),
              ),
              const SizedBox(height: 8),
              Text(
                user.email,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const Spacer(),
              if (isPending)
                FilledButton.icon(
                  onPressed: _refreshing ? null : _checkStatus,
                  icon: _refreshing
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.refresh),
                  label: const Text('تحديث الحالة'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _logout,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('تسجيل الخروج'),
              ),
              if (isRejected) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text('العودة لتسجيل الدخول'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
