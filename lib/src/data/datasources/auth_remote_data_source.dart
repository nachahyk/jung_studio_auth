import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/auth_repository.dart' show WrongPasswordException;

/// The deep link Supabase/Google redirect back into the app on mobile.
/// Must also be registered in Supabase Dashboard > Authentication >
/// URL Configuration > Redirect URLs.
const oauthRedirectUrl = 'com.aimjung.aimjung://login-callback/';

/// Thin wrapper around `supabase.auth` and the `profiles` table.
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<void> signInAnonymously() => _client.auth.signInAnonymously();

  Future<void> signInWithEmailPassword(String email, String password) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<AuthResponse> signUpWithEmailPassword(
    String email,
    String password, {
    required String fullName,
    String? phone,
    String? address,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (address != null && address.isNotEmpty) 'address': address,
      },
    );
  }

  Future<void> signInWithGoogle() {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : oauthRedirectUrl,
    );
  }

  /// Emails [email] a link that signs the user back in for a password
  /// change. Following it fires [AuthChangeEvent.passwordRecovery] (see
  /// [onPasswordRecovery]). Supabase returns success even for an unknown
  /// address, so this never reveals whether an account exists.
  ///
  /// Same redirect as Google sign-in: the Site URL on web, the app's deep
  /// link on mobile (already in Supabase's Redirect URLs list).
  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth.resetPasswordForEmail(
      email,
      redirectTo: kIsWeb ? null : oauthRedirectUrl,
    );
  }

  /// Fires when the user arrives through a password-reset link: they now
  /// hold a session, but only to choose a new password.
  Stream<void> get onPasswordRecovery =>
      _client.auth.onAuthStateChange.where((state) => state.event == AuthChangeEvent.passwordRecovery);

  /// Signs in again with the current account's email and [password], to
  /// prove the user knows it before a password change. A fresh sign-in also
  /// satisfies Supabase's optional "Secure password change" setting, which
  /// otherwise asks for reauthentication on sessions older than a day.
  /// Throws [WrongPasswordException] when [password] is wrong.
  Future<void> verifyPassword(String password) async {
    final email = _client.auth.currentUser?.email;
    if (email == null) throw const WrongPasswordException();
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      if (error.code == 'invalid_credentials') throw const WrongPasswordException();
      rethrow;
    }
  }

  Future<void> updatePassword(String newPassword) {
    return _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Adds [tourId] to the signed-in account's `completed_tours` user
  /// metadata (Supabase merges top-level metadata keys, so other keys are
  /// untouched). Every account — anonymous included — may update its own.
  Future<void> addCompletedTour(String tourId) async {
    final current = completedToursFromMetadata(_client.auth.currentUser?.userMetadata);
    if (current.contains(tourId)) return;
    await _client.auth.updateUser(UserAttributes(data: {'completed_tours': [...current, tourId]}));
  }

  Future<Map<String, dynamic>?> fetchProfile(String userId) {
    return _client.from('profiles').select().eq('id', userId).maybeSingle();
  }

  User? get currentUser => _client.auth.currentUser;

  Future<Map<String, dynamic>> updateProfile(
    String userId, {
    required String fullName,
    String? phone,
    String? address,
    double? addressLat,
    double? addressLng,
  }) {
    return _client
        .from('profiles')
        .update({
          'full_name': fullName,
          'phone': phone,
          'address': address,
          'address_lat': addressLat,
          'address_lng': addressLng,
        })
        .eq('id', userId)
        .select()
        .single();
  }
}

/// Reads the `completed_tours` list out of Supabase auth user metadata,
/// tolerating it being absent or malformed.
/// Whether a Supabase auth user can sign in with a password: one of their
/// linked providers is `email` (Google-only and anonymous users have none).
bool hasPasswordFromAppMetadata(Map<String, dynamic> appMetadata) {
  final providers = appMetadata['providers'];
  if (providers is List) return providers.contains('email');
  return appMetadata['provider'] == 'email';
}

Set<String> completedToursFromMetadata(Map<String, dynamic>? metadata) {
  final raw = metadata?['completed_tours'];
  return raw is List ? raw.whereType<String>().toSet() : <String>{};
}
