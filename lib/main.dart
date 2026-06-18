import 'package:flutter/material.dart';

import 'app/app_scope.dart';
import 'app/app_settings.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_page.dart';
import 'theme/app_scroll_behavior.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = AppSettings();
  await settings.load();
  runApp(ZhishiApp(settings: settings));
}

/// Root app widget that injects settings and the global Material 3 theme.
class ZhishiApp extends StatelessWidget {
  const ZhishiApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      child: AnimatedBuilder(
        animation: settings,
        builder: (context, _) {
          return MaterialApp(
            title: '知拾',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(settings.seedColor),
            scrollBehavior: const AppScrollBehavior(),
            home: settings.hasSeenOnboarding
                ? const MainShell()
                : const OnboardingPage(),
          );
        },
      ),
    );
  }
}
