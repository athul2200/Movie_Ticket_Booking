import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection settings shared by the Android app and Admin web app.
///
/// Pass the project's publishable key at build time with
/// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Never use a Supabase secret
/// or service_role key in a Flutter client.
abstract final class SupabaseConfig {
  static const String projectUrl = 'https://fsxowmhwbwhdscbczdqn.supabase.co';
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => publishableKey.isNotEmpty;
}

/// Initializes Supabase when a publishable key is supplied.
///
/// Supabase is currently an additional integration; Firebase remains the
/// authentication provider and must continue to start if Supabase is not yet
/// configured or temporarily unavailable.
Future<void> initializeSupabase() async {
  if (!SupabaseConfig.isConfigured) {
    debugPrint(
      '[Supabase] Not initialized: SUPABASE_PUBLISHABLE_KEY was not provided.',
    );
    return;
  }

  try {
    await Supabase.initialize(
      url: SupabaseConfig.projectUrl,
      publishableKey: SupabaseConfig.publishableKey,
      // Supabase verifies Firebase-issued JWTs through its configured Firebase
      // third-party auth integration. No Supabase Auth session is created.
      accessToken: () async {
        return FirebaseAuth.instance.currentUser?.getIdToken() ??
            Future<String?>.value();
      },
    );
    debugPrint('[Supabase] Initialized.');
  } catch (error, stackTrace) {
    // Keep the current Firebase-backed app usable if this optional service
    // cannot initialize. Do not log the key or other credentials.
    debugPrint('[Supabase] Initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
