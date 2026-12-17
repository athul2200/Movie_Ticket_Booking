import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/navigation/app_router.dart';
import 'package:booking/widgets/network_overlay.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/services/auth_service.dart';
import 'package:booking/core/config/supabase_config.dart';

// ============================================================
// Main Entry Point — Movix Movie Booking App
// Initialisation order:
//   1. WidgetsFlutterBinding.ensureInitialized()
//   2. initializeSupabase()         ← Supabase client setup (non-blocking)
//   3. MockData.loadData()          ← SharedPreferences data
//   4. AuthService.startObserving() ← session observer placeholder
//   5. runApp(MyApp())
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ThemeController.instance.load();

  await initializeSupabase();

  await MockData.loadData();

  AuthService.instance.startObserving();

  runApp(const MyApp());
}

// ── Main App ─────────────────────────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'Movix',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeController.instance.mode,
        navigatorKey: appNavigatorKey,
        initialRoute: AppRouter.splash,
        onGenerateRoute: AppRouter.generateRoute,
        builder: (context, child) {
          return NetworkOverlay(child: child!);
        },
      ),
    );
  }
}
