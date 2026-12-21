import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/navigation_service.dart';
import 'package:moamen_app/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppThemeController.load();
  runApp(const ProviderScope(child: MoamenApp()));
}

class MoamenApp extends StatelessWidget {
  const MoamenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppThemeController.isDark,
      builder: (context, isDark, _) => MaterialApp(
        navigatorKey: NavigationService.navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'مؤمن',
        theme: AppThemes.light(),
        darkTheme: AppThemes.dark(),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: const IslamicSplashScreen(),
        builder: (context, child) => RepaintBoundary(
          key: AppThemeController.captureKey,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: child!,
          ),
        ),
      ),
    );
  }
}
