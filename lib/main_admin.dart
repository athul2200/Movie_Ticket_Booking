import 'package:flutter/material.dart';
import 'package:booking/theme/app_theme.dart';
import 'package:booking/screens/admin/admin_auth_gate.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/core/config/supabase_config.dart';

// ============================================================
// Admin Entry Point — Movix Admin Web App
// Deployed to Netlify as a Flutter web build:
//   flutter build web -t lib/main_admin.dart
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeSupabase();

  await MockData.loadData();
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Movix Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AdminAuthGate(),
    );
  }
}
