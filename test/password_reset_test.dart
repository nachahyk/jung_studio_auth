import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jung_studio_auth/jung_studio_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

class _Repo implements AuthRepository {
  _Repo({this.failWith});

  final Exception? failWith;
  final users = StreamController<AppUser?>.broadcast();
  final recoveries = StreamController<void>.broadcast();
  final resetEmails = <String>[];
  final newPasswords = <String>[];

  @override
  Stream<AppUser?> authStateChanges() => users.stream;

  @override
  Stream<void> passwordRecoveryRequests() => recoveries.stream;

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (failWith != null) throw failWith!;
    resetEmails.add(email);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (failWith != null) throw failWith!;
    newPasswords.add(newPassword);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _user = AppUser(id: 'u1', isAnonymous: false, email: 'a@b.co');

const _strings = LoginPageStrings(
  signInSubtitle: 'Sign in',
  signUpSubtitle: 'Sign up',
  fullNameLabel: 'Name',
  fullNameRequired: 'Name required',
  phoneLabel: 'Phone',
  addressLabel: 'Address',
  emailLabel: 'Email',
  passwordLabel: 'Password',
  signInButton: 'Sign In',
  createAccountButton: 'Create',
  toggleToSignUp: 'To sign up',
  toggleToSignIn: 'To sign in',
  orDivider: 'or',
  continueWithGoogle: 'Google',
  continueAsGuest: 'Guest',
  confirmEmailSent: 'Confirm',
  forgotPasswordButton: 'Forgot password?',
  forgotPasswordTitle: 'Reset your password',
  forgotPasswordMessage: 'We will email you a link.',
  emailRequired: 'Email required',
  sendResetLinkButton: 'Send Link',
  cancelButton: 'Cancel',
  resetLinkSent: 'Link sent',
);

void main() {
  test('a reset link visit signs in as AuthPasswordRecovery, still counted as signed in', () async {
    final repo = _Repo();
    final cubit = AuthCubit(repo);
    // Recovery fires before the user arrives (the user waits on a profile fetch).
    repo.recoveries.add(null);
    repo.users.add(_user);
    await cubit.stream.firstWhere((s) => s is AuthAuthenticated);
    expect(cubit.state, isA<AuthPasswordRecovery>());
    expect(cubit.state, isA<AuthAuthenticated>());
  });

  test('a recovery event for an already-signed-in user switches them over', () async {
    final repo = _Repo();
    final cubit = AuthCubit(repo);
    repo.users.add(_user);
    await cubit.stream.firstWhere((s) => s is AuthAuthenticated);
    expect(cubit.state, isNot(isA<AuthPasswordRecovery>()));

    repo.recoveries.add(null);
    await cubit.stream.firstWhere((s) => s is AuthPasswordRecovery);
  });

  test('saving a new password ends the recovery, even when the user re-emits', () async {
    final repo = _Repo();
    final cubit = AuthCubit(repo);
    repo.recoveries.add(null);
    repo.users.add(_user);
    await cubit.stream.firstWhere((s) => s is AuthPasswordRecovery);

    expect(await cubit.updatePassword('secret123'), isNull);
    expect(repo.newPasswords, ['secret123']);
    expect(cubit.state, isA<AuthAuthenticated>());
    expect(cubit.state, isNot(isA<AuthPasswordRecovery>()));

    // Supabase emits userUpdated after updateUser: that mustn't restart it.
    repo.users.add(_user);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isNot(isA<AuthPasswordRecovery>()));
  });

  test('a failed password update keeps the recovery and returns the message', () async {
    final repo = _Repo(failWith: const AuthException('Password is too weak'));
    final cubit = AuthCubit(repo);
    repo.recoveries.add(null);
    repo.users.add(_user);
    await cubit.stream.firstWhere((s) => s is AuthPasswordRecovery);

    expect(await cubit.updatePassword('x'), 'Password is too weak');
    expect(cubit.state, isA<AuthPasswordRecovery>());
  });

  test('a failed reset email returns the message without touching the session', () async {
    final repo = _Repo(failWith: const AuthException('Rate limit exceeded'));
    final cubit = AuthCubit(repo);
    repo.users.add(_user);
    await cubit.stream.firstWhere((s) => s is AuthAuthenticated);

    expect(await cubit.sendPasswordResetEmail('a@b.co'), 'Rate limit exceeded');
    expect(cubit.state, isA<AuthAuthenticated>());
  });

  testWidgets('Forgot password? sends a reset link to the email in the form', (tester) async {
    final repo = _Repo();
    final cubit = AuthCubit(repo);
    repo.users.add(null);
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const LoginPage(appName: 'Test', strings: _strings)),
    ));
    await tester.pump();

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a@b.co');
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);

    await tester.tap(find.text('Send Link'));
    await tester.pumpAndSettle();
    expect(repo.resetEmails, ['a@b.co']);
    expect(find.text('Link sent'), findsOneWidget);
  });

  testWidgets('the reset dialog asks for an email when it is empty', (tester) async {
    final repo = _Repo();
    final cubit = AuthCubit(repo);
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const LoginPage(appName: 'Test', strings: _strings)),
    ));

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send Link'));
    await tester.pumpAndSettle();
    expect(find.text('Email required'), findsOneWidget);
    expect(repo.resetEmails, isEmpty);
  });

  test('only accounts with an email identity have a password to change', () {
    expect(hasPasswordFromAppMetadata({'provider': 'email', 'providers': ['email']}), isTrue);
    expect(hasPasswordFromAppMetadata({'provider': 'google', 'providers': ['google', 'email']}), isTrue);
    expect(hasPasswordFromAppMetadata({'provider': 'google', 'providers': ['google']}), isFalse);
    expect(hasPasswordFromAppMetadata({'provider': 'email'}), isTrue);
    expect(hasPasswordFromAppMetadata({}), isFalse);
  });
}
