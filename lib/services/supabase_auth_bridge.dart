import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:booking/core/config/supabase_config.dart';

/// Ensures the signed-in Firebase user has Supabase's generic Postgres role
/// claim. The callable function preserves and validates Movix role claims.
class SupabaseAuthBridge {
  SupabaseAuthBridge._();

  static final SupabaseAuthBridge instance = SupabaseAuthBridge._();

  Future<void> ensureAccessClaims() async {
    if (!SupabaseConfig.isConfigured) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFunctions.instance
          .httpsCallable('ensureSupabaseAccessClaims')
          .call<void>();
      await user.getIdToken(true);
    } on FirebaseFunctionsException catch (error, stackTrace) {
      // Do not block existing Firebase login if the backend has not yet been
      // deployed; Supabase requests will remain denied by RLS until it is.
      debugPrint(
        '[SupabaseAuthBridge] Claim synchronization failed: '
        'code=${error.code}, message=${error.message ?? ''}',
      );
      debugPrintStack(stackTrace: stackTrace);
    } catch (error, stackTrace) {
      debugPrint(
        '[SupabaseAuthBridge] Claim synchronization failed: '
        '${error.runtimeType}: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
