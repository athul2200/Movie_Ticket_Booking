import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection settings shared by the mobile app and Admin web app.
///
/// Pass the project's publishable key at build time with
/// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Never use a Supabase secret
/// or service_role key in a Flutter client.
abstract final class SupabaseConfig {
  static const String projectUrl = 'https://jknxgdrgffxnfwsjbiye.supabase.co';
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_-F-1Sl5McdiXaTgcG0JLDg_I6RFwEti',
  );

  static bool get isConfigured =>
      projectUrl.isNotEmpty && publishableKey.isNotEmpty;

  static bool initialized = false;
  static String? lastInitError;
}

/// Initializes Supabase when URL and publishable key are supplied.
Future<void> initializeSupabase() async {
  if (!SupabaseConfig.isConfigured) {
    SupabaseConfig.initialized = false;
    SupabaseConfig.lastInitError =
        'Supabase URL or publishable key was not provided.';
    debugPrint('[Supabase] Not initialized: ${SupabaseConfig.lastInitError}');
    return;
  }

  try {
    await Supabase.initialize(
      url: SupabaseConfig.projectUrl,
      publishableKey: SupabaseConfig.publishableKey,
    );
    SupabaseConfig.initialized = true;
    SupabaseConfig.lastInitError = null;
    debugPrint('[Supabase] Initialized.');
  } catch (error, stackTrace) {
    SupabaseConfig.initialized = false;
    SupabaseConfig.lastInitError = error.toString();
    debugPrint('[Supabase] Initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
