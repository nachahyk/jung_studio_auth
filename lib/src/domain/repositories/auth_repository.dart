import '../entities/app_user.dart';

/// Contract for authentication, implemented by the data layer.
abstract class AuthRepository {
  /// Emits the current [AppUser] whenever the auth session changes, or
  /// `null` when signed out. Emits an initial value immediately based on
  /// any persisted session.
  Stream<AppUser?> authStateChanges();

  Future<void> signInAnonymously();
  Future<void> signInWithEmailPassword(String email, String password);

  /// Returns `true` when the account needs email confirmation before a
  /// session is created (Supabase's default "Confirm email" setting).
  /// [fullName], [phone], and [address] seed the new `profiles` row (via the
  /// `handle_new_user` trigger reading auth signup metadata) — only
  /// [fullName] is required.
  Future<bool> signUpWithEmailPassword(
    String email,
    String password, {
    required String fullName,
    String? phone,
    String? address,
  });
  Future<void> signInWithGoogle();
  Future<void> signOut();

  /// Emails [email] a password-reset link. Succeeds whether or not an
  /// account exists for it, so it can't be used to probe for accounts.
  Future<void> sendPasswordResetEmail(String email);

  /// Emits each time the user arrives back through a password-reset link.
  /// They are signed in by then, but should be asked for a new password
  /// before anything else.
  Stream<void> passwordRecoveryRequests();

  /// Sets a new password for the signed-in account.
  Future<void> updatePassword(String newPassword);

  /// Changes the signed-in account's password, after checking that
  /// [currentPassword] is right. Throws [WrongPasswordException] if not.
  Future<void> changePassword({required String currentPassword, required String newPassword});

  /// Records on the signed-in account that it has finished (or skipped) the
  /// first-run tour [tourId], so it isn't shown again on any device.
  Future<void> completeTour(String tourId);

  /// Updates the `profiles` row for [userId] and returns the refreshed
  /// [AppUser]. Passing `null` for [phone]/[address] clears that field.
  Future<AppUser> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    String? address,
    double? addressLat,
    double? addressLng,
  });
}

/// The password given to confirm a sensitive change (e.g. the current
/// password, before changing it) was wrong.
class WrongPasswordException implements Exception {
  const WrongPasswordException();

  @override
  String toString() => 'WrongPasswordException';
}
