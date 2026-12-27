import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';
import '../coming_soon/coming_soon_screen.dart';
import '../downloads/downloads_screen.dart';
import '../settings/settings_screen.dart';
import '../../core/services/push_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool isActive;

  const ProfileScreen({super.key, this.isActive = true});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _watchCount = 0;
  int _favoriteCount = 0;
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((_) {
      if (!mounted) return;
      setState(() {});
      _loadStats();
    });
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _loadStats();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _watchCount = 0;
          _favoriteCount = 0;
        });
      }
      return;
    }

    try {
      final db = Supabase.instance.client;
      final hist = await db
          .from('watch_history')
          .select('id')
          .eq('firebase_uid', user.uid);
      final fav = await db
          .from('favorites')
          .select('id')
          .eq('firebase_uid', user.uid);

      if (!mounted) return;
      setState(() {
        _watchCount = (hist as List).length;
        _favoriteCount = (fav as List).length;
      });
    } catch (_) {
      // Abaikan jika Supabase belum terkonfigurasi
    }
  }

  Future<void> _signIn() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (mounted &&
        (ok == true || FirebaseAuth.instance.currentUser != null)) {
      setState(() {});
      _loadStats();
    }
  }

  Future<void> _signOut() async {
    await PushService.removeToken();
    await GoogleSignIn.instance.signOut();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    setState(() {
      _watchCount = 0;
      _favoriteCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Header
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppTheme.primary,
                  backgroundImage: user?.photoURL != null
                      ? NetworkImage(user!.photoURL!)
                      : null,
                  child: user?.photoURL == null
                      ? const Icon(Icons.person_rounded,
                          size: 36, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  user?.displayName ?? 'Guest User',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (user?.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    user!.email!,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (user == null)
                  ElevatedButton(
                    onPressed: _signIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Masuk dengan Google'),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statItem('Watch', '$_watchCount'),
                      _statItem('Favorite', '$_favoriteCount'),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Menu (tanpa Community)
          if (user != null)
            _menuTile(
              icon: Icons.edit_outlined,
              title: 'Edit Profil & Username',
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const EditProfileScreen()));
                if (mounted) setState(() {});
              },
            ),
          _menuTile(
            icon: Icons.download_outlined,
            title: 'Downloads',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DownloadsScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.upcoming_outlined,
            title: 'Coming Soon',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ComingSoonScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.settings_outlined,
            title: 'Settings',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          _menuTile(
            icon: Icons.info_outline_rounded,
            title: 'About ${AppConfig.appName}',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: AppConfig.appName,
                applicationVersion: '1.0.0',
              );
            },
          ),
          if (user != null) ...[
            const SizedBox(height: 8),
            _menuTile(
              icon: Icons.logout_rounded,
              title: 'Sign Out',
              color: Colors.redAccent,
              onTap: _signOut,
            ),
          ],
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: color ?? AppTheme.textPrimary),
        title: Text(
          title,
          style: TextStyle(color: color ?? AppTheme.textPrimary),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppTheme.textSecondary,
        ),
        onTap: onTap,
      ),
    );
  }
}
