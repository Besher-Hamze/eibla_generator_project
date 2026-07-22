import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/projects_provider.dart';
import '../../widgets/ebla_logo.dart';
import '../auth/login_screen.dart';
import '../auth/account_status_screen.dart';
import 'student/student_home.dart';
import 'doctor/doctor_home.dart';
import 'doctor/doctor_supervised_projects_screen.dart';
import '../shared/reference_projects_screen.dart';
import '../student/my_team_projects_screen.dart';
import '../student/invitations_screen.dart';
import '../shared/notifications_screen.dart';
import '../shared/ai_chat_screen.dart';
import '../shared/doctors_screen.dart';
import '../settings/server_settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _myProjectsKey = GlobalKey<MyTeamProjectsScreenState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user == null) return;
      context.read<NotificationsProvider>().fetch(auth.api);
      if (!auth.user!.isStudent) {
        context.read<TeamProvider>().fetchSupervisorPending(auth.api);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!user.isApproved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AccountStatusScreen()),
          (_) => false,
        );
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final notif = context.watch<NotificationsProvider>();
    final isStudent = user.isStudent;
    final teamProv = isStudent ? null : context.watch<TeamProvider>();

    final studentPages = [
      const StudentHome(),
      MyTeamProjectsScreen(key: _myProjectsKey),
      const InvitationsScreen(),
      const AiChatScreen(),
      const NotificationsScreen(),
    ];

    final doctorPages = const [
      DoctorHome(),
      DoctorSupervisedProjectsScreen(),
      ReferenceProjectsScreen(),
      DoctorsScreen(),
      NotificationsScreen(),
    ];

    final studentDestinations = [
      const NavigationDestination(icon: Icon(Icons.library_books_outlined), selectedIcon: Icon(Icons.library_books), label: 'المرجع'),
      const NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'مشروعي'),
      const NavigationDestination(icon: Icon(Icons.mail_outlined), selectedIcon: Icon(Icons.mail), label: 'دعوات'),
      const NavigationDestination(icon: Icon(Icons.smart_toy_outlined), selectedIcon: Icon(Icons.smart_toy), label: 'المساعد'),
      NavigationDestination(
        icon: Badge(isLabelVisible: notif.unread > 0, label: Text('${notif.unread}'), child: const Icon(Icons.notifications_outlined)),
        selectedIcon: const Icon(Icons.notifications),
        label: 'تنبيهات',
      ),
    ];

    final doctorDestinations = [
      NavigationDestination(
        icon: Badge(
          isLabelVisible: (teamProv?.supervisorPending.isNotEmpty ?? false),
          label: Text('${teamProv?.supervisorPending.length ?? 0}'),
          child: const Icon(Icons.inbox_outlined),
        ),
        selectedIcon: const Icon(Icons.inbox),
        label: 'الطلبات',
      ),
      const NavigationDestination(
        icon: Icon(Icons.folder_shared_outlined),
        selectedIcon: Icon(Icons.folder_shared),
        label: 'مشاريعي',
      ),
      const NavigationDestination(
        icon: Icon(Icons.library_books_outlined),
        selectedIcon: Icon(Icons.library_books),
        label: 'المرجع',
      ),
      const NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'الدكاترة'),
      NavigationDestination(
        icon: Badge(isLabelVisible: notif.unread > 0, label: Text('${notif.unread}'), child: const Icon(Icons.notifications_outlined)),
        selectedIcon: const Icon(Icons.notifications),
        label: 'تنبيهات',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: EblaAppBarTitle(
          title: isStudent ? 'طالب — ${user.name}' : 'دكتور — ${user.name}',
        ),
        actions: [
          IconButton(
            tooltip: 'إعدادات الخادم',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServerSettingsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: isStudent ? studentPages : doctorPages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (isStudent && i == 1) {
            _myProjectsKey.currentState?.reload();
          }
          if (!isStudent) {
            final api = context.read<AuthProvider>().api;
            if (i == 1) context.read<TeamProvider>().fetchSupervisorProjects(api);
            if (i == 2) context.read<ProjectsProvider>().fetchProjects(api);
          }
        },
        destinations: isStudent ? studentDestinations : doctorDestinations,
      ),
    );
  }
}
