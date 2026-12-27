import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'core/config/app_config.dart';
import 'core/services/push_service.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'data/services/user_store.dart';
import 'features/navigation/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  await GoogleSignIn.instance.initialize();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    // RLS Supabase memverifikasi token Firebase.
    accessToken: () async =>
        await FirebaseAuth.instance.currentUser?.getIdToken(),
  );
  await AppSettings.instance.load();
  FirebaseAuth.instance.authStateChanges().listen((user) {
    if (user == null) return;
    UserStore.ensureProfile(user);
    UserStore.ensureSuperAdmin(user);
  });

  if (kReleaseMode) {
    // Jangan tampilkan stack trace ke pengguna.
    ErrorWidget.builder = (_) => const Material(
          color: AppTheme.background,
          child: Center(child: Text('Bagian ini gagal ditampilkan.')),
        );
  }

  runApp(const ProviderScope(child: XStreamApp()));
}

class XStreamApp extends StatelessWidget {
  const XStreamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      navigatorKey: PushService.navigatorKey,
      scaffoldMessengerKey: PushService.messengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
