import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/push_service.dart';
import '../../core/update/check_update.dart';
import '../../core/widgets/brand.dart';
import '../auth/login_screen.dart';
import '../community/screens/community_hub_screen.dart';
import '../community/widgets/title_watcher.dart';
import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../profile/profile_screen.dart';
import '../schedule/schedule_screen.dart';
import '../search/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _visited = <int>{0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await PushService.start();
      if (mounted) await checkForUpdate(context);
    });
  }

  void _goToTab(int index) => setState(() {
        _index = index;
        _visited.add(index);
      });

  Widget _page(int i) => switch (i) {
        0 => HomeScreen(
            onOpenSearch: () => _goToTab(1),
            onOpenSchedule: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ScheduleScreen())),
          ),
        1 => const SearchScreen(),
        2 => const _CommunityGate(),
        3 => LibraryScreen(isActive: _index == 3),
        _ => ProfileScreen(isActive: _index == 4),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            // Tab baru dibuat saat pertama dibuka.
            children: List.generate(
                5, (i) => _visited.contains(i) ? _page(i) : const SizedBox()),
          ),
          const TitleWatcher(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goToTab,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.search_rounded), label: 'Search'),
          NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum_rounded),
              label: 'Komunitas'),
          NavigationDestination(
              icon: Icon(Icons.video_library_outlined),
              selectedIcon: Icon(Icons.video_library_rounded),
              label: 'Library'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile'),
        ],
      ),
    );
  }
}

/// Komunitas dan nobar butuh akun.
class _CommunityGate extends StatelessWidget {
  const _CommunityGate();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, snap) {
          if (snap.data != null) return const CommunityHubScreen();
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const XLogo(size: 64),
                  const SizedBox(height: 16),
                  const Text('Masuk untuk ngobrol dan nobar bareng.'),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: 'Masuk dengan Google',
                    icon: Icons.login_rounded,
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const LoginScreen())),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
