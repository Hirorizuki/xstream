import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void initState() {
    super.initState();
    _progress.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainShell()));
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(1, .7),
              radius: 1.1,
              colors: [Color(0xFF2A0B70), AppTheme.background],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const XLogo(),
                const SizedBox(height: 18),
                const Wordmark(size: 36),
                const SizedBox(height: 8),
                const Text('Watch Beyond Limits.'),
                const SizedBox(height: 64),
                SizedBox(
                  width: 120,
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (_, __) =>
                        LinearProgressIndicator(value: _progress.value),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
