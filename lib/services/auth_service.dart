import 'dart:async';

import 'package:booking/core/config/supabase_config.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// Auth Service — Supabase Authentication + public.profiles roles
// Role routing:
//   user  → /home
//   owner → /owner (requires valid assignedTheater)
//   admin → /admin
// ============================================================

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

enum UserRole { user, owner, admin }

/// Canonical theater keys used by MockData and the Owner module.
const Set<String> movixTheaterIds = {'Kairali', 'Nila'};

class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String phoneNumber;
  final UserRole role;
  final String? assignedTheater; // non-null for role == owner
  final bool isActive;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.phoneNumber,
    required this.role,
    required this.isActive,
    this.assignedTheater,
  });

  factory UserProfile.fromProfileRow(
    Map<String, dynamic> data, {
    String? expectedUid,
  }) {
    final rowId = (data['id'] as String?)?.trim() ?? expectedUid ?? '';
    if (rowId.isEmpty || (expectedUid != null && rowId != expectedUid)) {
      throw const InvalidRoleException();
    }

    final activeValue = data['is_active'];
    if (activeValue == false) {
      throw const AccountDisabledException();
    }
    if (activeValue != true) {
      throw const InvalidProfileException();
    }

    final roleValue = data['role'];
    final UserRole role;
    String? assignedTheater;

    switch (roleValue) {
      case 'user':
        role = UserRole.user;
        break;
      case 'admin':
        role = UserRole.admin;
        break;
      case 'owner':
        role = UserRole.owner;
        final theater = (data['assigned_theater'] as String?)?.trim();
        if (theater == null ||
            theater.isEmpty ||
            !movixTheaterIds.contains(theater)) {
          throw const NoTheaterAssignedException();
        }
        assignedTheater = theater;
        break;
      default:
        throw const InvalidRoleException();
    }

    return UserProfile(
      uid: rowId,
      email: (data['email'] as String?) ?? '',
      displayName: (data['display_name'] as String?) ?? '',
      phoneNumber: (data['phone_number'] as String?) ?? '',
      role: role,
      isActive: true,
      assignedTheater: assignedTheater,
    );
  }
}

abstract class AuthAppException implements Exception {
  final String userMessage;
  const AuthAppException(this.userMessage);
  @override
  String toString() => userMessage;
}

class AuthServiceException extends AuthAppException {
  const AuthServiceException(super.userMessage);
}

class EmailVerificationRequiredException extends AuthAppException {
  const EmailVerificationRequiredException([
    super.userMessage =
        'Account created! Please verify your email address, then sign in.',
  ]);
}

class ProfileNotFoundException extends AuthAppException {
  const ProfileNotFoundException()
    : super(
        'Account profile not found in database. Ensure the profiles table migration is applied.',
      );
}

class AccountDisabledException extends AuthAppException {
  const AccountDisabledException()
    : super('This Movix profile is inactive. Contact the administrator.');
}

class InvalidProfileException extends AuthAppException {
  const InvalidProfileException()
    : super(
        'The account profile is incomplete (is_active is missing). Please contact support.',
      );
}

class InvalidRoleException extends AuthAppException {
  const InvalidRoleException()
    : super('Account role configuration error. Please contact support.');
}

class NoTheaterAssignedException extends AuthAppException {
  const NoTheaterAssignedException()
    : super(
        'No valid theater (Kairali or Nila) is assigned to this owner profile. Set assigned_theater in Supabase profiles.',
      );
}

class ProfileFetchException extends AuthAppException {
  const ProfileFetchException([
    super.userMessage = 'Unable to verify your account. Please try again.',
  ]);
}

class AuthService with WidgetsBindingObserver {
  AuthService._();
  static final AuthService instance = AuthService._();

  UserProfile? _cachedProfile;
  UserProfile? get cachedProfile => _cachedProfile;

  SupabaseClient get _client {
    if (!SupabaseConfig.initialized) {
      throw AuthServiceException(
        SupabaseConfig.lastInitError != null
            ? 'Supabase could not initialize: ${SupabaseConfig.lastInitError}'
            : 'Supabase is not initialized. Check your connection and try again.',
      );
    }
    return Supabase.instance.client;
  }

  bool get isLoggedIn =>
      SupabaseConfig.initialized && _client.auth.currentSession != null;

  String? get currentUserId =>
      SupabaseConfig.initialized ? _client.auth.currentUser?.id : null;

  void startObserving() => WidgetsBinding.instance.addObserver(this);

  void _stopObserving() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && isLoggedIn) {
      _revalidateOnResume();
    }
  }

  Future<void> _revalidateOnResume() async {
    final uid = currentUserId;
    if (uid == null) return;
    try {
      final profile = await fetchProfile(uid);
      _cachedProfile = profile;
    } catch (_) {
      _cachedProfile = null;
      await _safeSignOut();
      appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/login',
        (r) => false,
      );
    }
  }

  Future<UserProfile> login(String email, String password) async {
    final AuthResponse response;
    try {
      response = await _client.auth
          .signInWithPassword(email: email.trim(), password: password)
          .timeout(const Duration(seconds: 15));
    } on AuthException catch (e) {
      debugPrint('Supabase sign-in failed: ${e.message}');
      rethrow;
    } on TimeoutException {
      throw const AuthServiceException(
        'Sign-in timed out. Check your internet connection and try again.',
      );
    }

    final user = response.user;
    if (user == null) {
      throw const AuthServiceException(
        'Sign-in did not return an authenticated user.',
      );
    }

    try {
      final profile = await fetchProfile(user.id);
      _cachedProfile = profile;
      return profile;
    } catch (_) {
      _cachedProfile = null;
      await _safeSignOut();
      rethrow;
    }
  }

  Future<UserProfile> registerUser({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final trimmedPhone = phoneNumber.trim();

    final AuthResponse response;
    try {
      response = await _client.auth
          .signUp(
            email: trimmedEmail,
            password: password,
            data: {'display_name': trimmedName, 'phone_number': trimmedPhone},
          )
          .timeout(const Duration(seconds: 15));
    } on AuthException catch (e) {
      debugPrint('Supabase sign-up failed: ${e.message}');
      rethrow;
    } on TimeoutException {
      throw const AuthServiceException(
        'Sign-up timed out. Check your internet connection and try again.',
      );
    }

    final user = response.user;
    if (user == null) {
      throw const AuthServiceException(
        'Registration did not return a user account. Please try again.',
      );
    }

    // When Supabase email confirmation is enabled, session is null until verified.
    if (response.session == null) {
      throw const EmailVerificationRequiredException();
    }

    try {
      // Ensure a profile row exists even if the auth trigger wasn't run yet.
      final existing = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (existing == null) {
        await _client.from('profiles').insert({
          'id': user.id,
          'email': trimmedEmail,
          'display_name': trimmedName,
          'phone_number': trimmedPhone,
          'role': 'user',
          'assigned_theater': null,
          'is_active': true,
        });
      }

      final profile = await fetchProfile(user.id);
      _cachedProfile = profile;
      return profile;
    } catch (e) {
      _cachedProfile = null;
      await _safeSignOut();
      rethrow;
    }
  }

  Future<UserProfile> fetchProfile(String uid) async {
    final Map<String, dynamic>? row;
    try {
      row = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
        'Supabase profile read failed: code=${e.code}, message=${e.message}\n$stackTrace',
      );
      throw ProfileFetchException(mapPostgrestError(e));
    } on TimeoutException {
      throw const ProfileFetchException(
        'Timed out while loading your profile. Check your connection and try again.',
      );
    } catch (e, stackTrace) {
      debugPrint('Profile read failed (${e.runtimeType}): $e\n$stackTrace');
      throw const ProfileFetchException();
    }

    if (row == null) {
      debugPrint('Profile missing for uid=$uid in public.profiles.');
      throw const ProfileNotFoundException();
    }

    final profile = UserProfile.fromProfileRow(row, expectedUid: uid);
    _cachedProfile = profile;
    return profile;
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth
          .resetPasswordForEmail(email.trim())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthServiceException(
        'Password reset request timed out. Please try again.',
      );
    }
  }

  Future<void> logout() async {
    _cachedProfile = null;
    _stopObserving();
    await _safeSignOut();
    startObserving();
  }

  Future<void> _safeSignOut() async {
    if (!SupabaseConfig.initialized) return;
    try {
      await _client.auth.signOut();
    } catch (e) {
      debugPrint('Supabase signOut failed: $e');
    }
  }

  static String mapSupabaseAuthError(AuthException error) {
    final msg = error.message.toLowerCase();
    final code = error.code?.toLowerCase() ?? '';

    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (code == 'email_not_confirmed' ||
        msg.contains('email not confirmed')) {
      return 'Please verify your email address before signing in.';
    }
    if (code == 'user_already_exists' ||
        msg.contains('already registered') ||
        msg.contains('already exists')) {
      return 'An account with this email already exists.';
    }
    if (code == 'weak_password' || msg.contains('password')) {
      if (msg.contains('least') || msg.contains('weak')) {
        return error.message;
      }
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        error.statusCode == '429') {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (msg.contains('network') || msg.contains('socket')) {
      return 'Network error. Please check your internet connection.';
    }
    return error.message.isNotEmpty
        ? error.message
        : 'Authentication failed. Please try again.';
  }

  static String mapPostgrestError(PostgrestException error) {
    if (error.code == '42P01' || error.message.contains('profiles')) {
      if (error.message.contains('does not exist') ||
          error.message.contains('schema cache')) {
        return 'Profiles table is not set up in Supabase yet. Run the SQL migration first.';
      }
    }
    if (error.code == '42501' ||
        error.message.toLowerCase().contains('row-level security')) {
      return 'Database permission denied by Row Level Security policy.';
    }
    return error.message.isNotEmpty
        ? error.message
        : 'A database error occurred. Please try again.';
  }
}
