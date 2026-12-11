import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AppAuthState> {
  AuthCubit(this._repository) : super(const AuthInitial()) {
    // The recovery event arrives before the user does (the user waits on a
    // profile fetch), so it only raises a flag that the user emission reads;
    // if the user is somehow already here, switch them over right away.
    _recoverySubscription = _repository.passwordRecoveryRequests().listen((_) {
      _recoveryPending = true;
      final current = state;
      if (current is AuthAuthenticated && current is! AuthPasswordRecovery) {
        emit(AuthPasswordRecovery(current.user));
      }
    });
    _subscription = _repository.authStateChanges().listen(
      (user) {
        if (user == null) {
          _recoveryPending = false;
          emit(const AuthUnauthenticated());
        } else {
          emit(_recoveryPending ? AuthPasswordRecovery(user) : AuthAuthenticated(user));
        }
      },
      onError: (Object error) => emit(AuthError(error.toString())),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _subscription;
  late final StreamSubscription<void> _recoverySubscription;
  bool _recoveryPending = false;

  Future<void> signInAnonymously() async {
    try {
      await _repository.signInAnonymously();
    } catch (error) {
      emit(AuthError(error.toString()));
    }
  }

  Future<void> signInWithEmailPassword(String email, String password) async {
    try {
      await _repository.signInWithEmailPassword(email, password);
    } catch (error) {
      emit(AuthError(error.toString()));
    }
  }

  /// Returns `true` when the account needs email confirmation before a
  /// session is created.
  Future<bool> signUpWithEmailPassword(
    String email,
    String password, {
    required String fullName,
    String? phone,
    String? address,
  }) async {
    try {
      return await _repository.signUpWithEmailPassword(
        email,
        password,
        fullName: fullName,
        phone: phone,
        address: address,
      );
    } catch (error) {
      emit(AuthError(error.toString()));
      return false;
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      await _repository.signInWithGoogle();
    } catch (error) {
      emit(AuthError(error.toString()));
    }
  }

  Future<void> signOut() => _repository.signOut();

  /// Emails [email] a password-reset link. Returns `null` on success, else
  /// an error message for the caller to show.
  ///
  /// Unlike sign-in, a failure here is *not* emitted as [AuthError]: that
  /// state reads as signed-out to the router, and a guest asking for a reset
  /// from a sign-in overlay shouldn't lose their guest session over it.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(email);
      return null;
    } catch (error) {
      return _messageOf(error);
    }
  }

  /// Sets a new password for the signed-in account and, if this was a
  /// password-reset visit, ends it (back to plain [AuthAuthenticated]).
  /// Returns `null` on success, else an error message — never [AuthError],
  /// which would read as signed-out and throw the user off the reset page.
  Future<String?> updatePassword(String newPassword) async {
    try {
      await _repository.updatePassword(newPassword);
    } catch (error) {
      return _messageOf(error);
    }
    _recoveryPending = false;
    final current = state;
    if (current is AuthPasswordRecovery) emit(AuthAuthenticated(current.user));
    return null;
  }

  /// Changes the signed-in account's password after checking
  /// [currentPassword]. Returns `null` on success, [wrongCurrentPasswordMessage]
  /// if [currentPassword] was wrong, or else the error's own message. Like
  /// [updatePassword], never emits [AuthError] (that reads as signed-out).
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String wrongCurrentPasswordMessage,
  }) async {
    try {
      await _repository.changePassword(currentPassword: currentPassword, newPassword: newPassword);
      return null;
    } on WrongPasswordException {
      return wrongCurrentPasswordMessage;
    } catch (error) {
      return _messageOf(error);
    }
  }

  static String _messageOf(Object error) => error is AuthException ? error.message : error.toString();

  /// Marks the first-run tour [tourId] as done for the signed-in account.
  ///
  /// Applied to the in-memory user right away (so the tour can't reappear
  /// this session even if saving fails or is slow), then saved to the
  /// account. A failed save is deliberately *not* surfaced as [AuthError]:
  /// that state reads as signed-out to the router, and a tour flag isn't
  /// worth bouncing the user to the login screen over — worst case, the
  /// tour shows once more on their next visit.
  Future<void> completeTour(String tourId) async {
    final current = state;
    if (current is! AuthAuthenticated || current.user.hasCompletedTour(tourId)) return;
    emit(AuthAuthenticated(current.user.withCompletedTour(tourId)));
    try {
      await _repository.completeTour(tourId);
    } catch (_) {
      // Best effort — see the doc comment above.
    }
  }

  /// Returns `true` on success. On failure, emits [AuthError] and leaves the
  /// caller to read [AppAuthState] for the message (matching the other
  /// sign-in/up methods' error-reporting convention).
  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? address,
    double? addressLat,
    double? addressLng,
  }) async {
    final currentState = state;
    if (currentState is! AuthAuthenticated) return false;

    try {
      final updated = await _repository.updateProfile(
        userId: currentState.user.id,
        fullName: fullName,
        phone: phone,
        address: address,
        addressLat: addressLat,
        addressLng: addressLng,
      );
      emit(AuthAuthenticated(updated));
      return true;
    } catch (error) {
      emit(AuthError(error.toString()));
      return false;
    }
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    _recoverySubscription.cancel();
    return super.close();
  }
}
