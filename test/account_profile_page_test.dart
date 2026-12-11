import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:core_infra/core_infra.dart' show LocaleCubit, ThemeModeCubit;
import 'package:jung_studio_auth/jung_studio_auth.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.initialUser);

  final AppUser initialUser;
  final _controller = StreamController<AppUser?>();
  Map<String, Object?>? lastUpdate;
  bool signedOut = false;

  @override
  Stream<void> passwordRecoveryRequests() => const Stream.empty();

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}

  /// The password [changePassword] accepts as the current one.
  String currentPassword = 'old-secret';
  final changedTo = <String>[];

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    if (currentPassword != this.currentPassword) throw const WrongPasswordException();
    changedTo.add(newPassword);
  }

  @override
  Stream<AppUser?> authStateChanges() {
    _controller.add(initialUser);
    return _controller.stream;
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    String? address,
    double? addressLat,
    double? addressLng,
  }) async {
    lastUpdate = {
      'fullName': fullName,
      'phone': phone,
      'address': address,
      'addressLat': addressLat,
      'addressLng': addressLng,
    };
    return AppUser(
      id: userId,
      isAnonymous: false,
      email: initialUser.email,
      fullName: fullName,
      phone: phone,
      address: address,
      addressLat: addressLat,
      addressLng: addressLng,
    );
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    _controller.add(null);
  }

  @override
  Future<void> signInAnonymously() async {}
  @override
  Future<void> signInWithEmailPassword(String email, String password) async {}
  @override
  Future<bool> signUpWithEmailPassword(String email, String password,
          {required String fullName, String? phone, String? address}) async =>
      false;
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> completeTour(String tourId) async {}
}

const _strings = AccountProfilePageStrings(
  title: 'Profile',
  guestName: 'Guest',
  guestBadge: 'Guest account',
  emailLabel: 'Email',
  phoneLabel: 'Phone',
  addressLabel: 'Address',
  memberSinceLabel: 'Member since',
  notSet: 'Not set',
  editButton: 'Edit profile',
  editTitle: 'Edit your profile',
  fullNameLabel: 'Full name',
  fullNameRequired: 'Please enter your name',
  saveButton: 'Save',
  savedMessage: 'Profile updated',
  signOutButton: 'Sign out',
  preferencesTitle: 'Preferences',
  languageLabel: 'Language',
  themeLabel: 'Theme',
  themeSystem: 'Match device',
  themeLight: 'Light',
  themeDark: 'Dark',
  changePassword: ChangePasswordStrings(
    button: 'Change password',
    title: 'Change your password',
    currentPasswordLabel: 'Current password',
    newPasswordLabel: 'New password',
    confirmPasswordLabel: 'Confirm new password',
    passwordTooShort: 'Too short',
    passwordsDoNotMatch: 'No match',
    passwordMustDiffer: 'Must differ',
    wrongCurrentPassword: 'Wrong current password',
    saveButton: 'Save password',
    changedMessage: 'Password changed',
  ),
);

const _user = AppUser(
  id: 'u1',
  isAnonymous: false,
  email: 'nok@example.com',
  fullName: 'Nok Jung',
  hasPassword: true,
  address: '1 Sukhumvit Rd',
  addressLat: 13.7,
  addressLng: 100.5,
);

late SharedPreferences _prefs;
late LocaleCubit _localeCubit;
late ThemeModeCubit _themeModeCubit;

Future<_FakeAuthRepository> _pump(WidgetTester tester, AppUser user) async {
  // Tall enough that the whole page (incl. Preferences and Sign out) fits.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = _FakeAuthRepository(user);
  final cubit = AuthCubit(repository);
  addTearDown(cubit.close);
  SharedPreferences.setMockInitialValues({});
  _prefs = await SharedPreferences.getInstance();
  _localeCubit = LocaleCubit(_prefs);
  _themeModeCubit = ThemeModeCubit(_prefs);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider.value(value: _localeCubit),
        BlocProvider.value(value: _themeModeCubit),
      ],
      child: const MaterialApp(home: AccountProfilePage(strings: _strings)),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('shows identity details, with a placeholder for empty fields', (tester) async {
    await _pump(tester, _user);

    expect(find.text('Nok Jung'), findsOneWidget);
    expect(find.text('NJ'), findsOneWidget);
    expect(find.text('nok@example.com'), findsOneWidget);
    expect(find.text('1 Sukhumvit Rd'), findsOneWidget);
    expect(find.text('Not set'), findsNWidgets(2)); // phone + member since
    expect(find.text('Guest account'), findsNothing);
  });

  testWidgets('anonymous users are shown as a guest', (tester) async {
    await _pump(tester, const AppUser(id: 'g', isAnonymous: true));

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Guest account'), findsOneWidget);
  });

  testWidgets('editing saves name and phone without clearing the address', (tester) async {
    final repository = await _pump(tester, _user);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Nok J.');
    await tester.enterText(find.widgetWithText(TextFormField, 'Phone'), '0812345678');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate, {
      'fullName': 'Nok J.',
      'phone': '0812345678',
      'address': '1 Sukhumvit Rd',
      'addressLat': 13.7,
      'addressLng': 100.5,
    });
    expect(find.text('Edit your profile'), findsNothing);
    expect(find.text('Profile updated'), findsOneWidget);
    expect(find.text('Nok J.'), findsOneWidget);
  });

  testWidgets('an empty name is rejected', (tester) async {
    final repository = await _pump(tester, _user);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), '  ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your name'), findsOneWidget);
    expect(repository.lastUpdate, isNull);
  });

  testWidgets('sign out calls the repository', (tester) async {
    final repository = await _pump(tester, _user);

    // Below the fold on the default 800x600 test surface.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(repository.signedOut, isTrue);
  });

  testWidgets('Preferences shows the current language and theme', (tester) async {
    await _pump(tester, _user);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Match device'), findsOneWidget);
  });

  testWidgets('changing the language from the profile updates the app setting', (tester) async {
    await _pump(tester, _user);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ไทย'));
    await tester.pumpAndSettle();
    expect(_localeCubit.state.languageCode, 'th');
    expect(_prefs.getString('locale_code'), 'th', reason: 'remembered');
    expect(find.text('ไทย'), findsOneWidget, reason: 'the row shows the new choice');
  });

  testWidgets('changing the theme from the profile updates the app setting', (tester) async {
    await _pump(tester, _user);
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(_themeModeCubit.state, ThemeMode.dark);
    expect(_prefs.getString('theme_mode'), 'dark');
    expect(find.text('Dark'), findsOneWidget);
  });

  group('change password', () {
    Future<void> fill(WidgetTester tester, {required String current, required String next, String? confirm}) async {
      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Current password'), current);
      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), next);
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), confirm ?? next);
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
    }

    testWidgets('is offered only to accounts with a password', (tester) async {
      await _pump(tester, _user);
      expect(find.text('Change password'), findsOneWidget);
    });

    testWidgets('is hidden for Google-only accounts and guests', (tester) async {
      await _pump(tester, const AppUser(id: 'g', isAnonymous: false, email: 'g@example.com'));
      expect(find.text('Change password'), findsNothing);
    });

    testWidgets('changes it with the right current password', (tester) async {
      final repository = await _pump(tester, _user);
      await fill(tester, current: 'old-secret', next: 'new-secret');

      expect(repository.changedTo, ['new-secret']);
      expect(find.text('Change your password'), findsNothing);
      expect(find.text('Password changed'), findsOneWidget);
    });

    testWidgets('a wrong current password is shown on that field and nothing changes', (tester) async {
      final repository = await _pump(tester, _user);
      await fill(tester, current: 'guess', next: 'new-secret');

      expect(repository.changedTo, isEmpty);
      expect(find.text('Wrong current password'), findsOneWidget);
      expect(find.text('Change your password'), findsOneWidget);
    });

    testWidgets('rejects a short, mismatched or unchanged new password', (tester) async {
      final repository = await _pump(tester, _user);
      await fill(tester, current: 'old-secret', next: '123');
      expect(find.text('Too short'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'new-secret');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), 'other');
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
      expect(find.text('No match'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'old-secret');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), 'old-secret');
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
      expect(find.text('Must differ'), findsOneWidget);
      expect(repository.changedTo, isEmpty);
    });
  });
}
