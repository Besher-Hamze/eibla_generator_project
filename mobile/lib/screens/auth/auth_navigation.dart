import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../home/home_shell.dart';
import 'account_status_screen.dart';

void navigateAfterAuth(BuildContext context) {
  final auth = context.read<AuthProvider>();
  final dest = auth.isApproved ? const HomeShell() : const AccountStatusScreen();
  Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => dest));
}
