import 'package:flutter/material.dart';

import '../core/constants/mogo_copy.dart';
import '../core/theme/colors/mogo_colors.dart';
import '../core/theme/theme/mogo_theme.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'navigation/mogo_router.dart';
import 'navigation/mogo_shell.dart';

class MogoApp extends StatefulWidget {
  const MogoApp({super.key, this.skipOnboarding = false});

  final bool skipOnboarding;

  @override
  State<MogoApp> createState() => _MogoAppState();
}

class _MogoAppState extends State<MogoApp> {
  final MogoRouter _router = MogoRouter();
  late bool _showHome = widget.skipOnboarding;

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: MogoCopy.appName,
      debugShowCheckedModeBanner: false,
      theme: MogoTheme.light,
      color: MogoColors.cream,
      home: MogoScope(
        router: _router,
        child: _showHome
            ? const MogoShell()
            : OnboardingScreen(
                onFinished: () => setState(() => _showHome = true),
              ),
      ),
    );
  }
}
