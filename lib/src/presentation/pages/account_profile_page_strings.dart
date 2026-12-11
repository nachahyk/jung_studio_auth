/// Every translatable string [AccountProfilePage] shows — caller-supplied for the
/// same reason as [LoginPageStrings]: this package has no l10n of its own.
class AccountProfilePageStrings {
  const AccountProfilePageStrings({
    required this.title,
    required this.guestName,
    required this.guestBadge,
    required this.emailLabel,
    required this.phoneLabel,
    required this.addressLabel,
    required this.memberSinceLabel,
    required this.notSet,
    required this.editButton,
    required this.editTitle,
    required this.fullNameLabel,
    required this.fullNameRequired,
    required this.saveButton,
    required this.savedMessage,
    required this.signOutButton,
    required this.preferencesTitle,
    required this.languageLabel,
    required this.themeLabel,
    required this.themeSystem,
    required this.themeLight,
    required this.themeDark,
    required this.changePassword,
  });

  final String title;
  final String guestName;
  final String guestBadge;
  final String emailLabel;
  final String phoneLabel;
  final String addressLabel;
  final String memberSinceLabel;

  /// Shown in place of an empty email/phone/address.
  final String notSet;
  final String editButton;
  final String editTitle;
  final String fullNameLabel;
  final String fullNameRequired;
  final String saveButton;
  final String savedMessage;
  final String signOutButton;

  /// The "Preferences" card: language and appearance, shared by every app.
  final String preferencesTitle;
  final String languageLabel;
  final String themeLabel;
  final String themeSystem;
  final String themeLight;
  final String themeDark;

  /// The "Change Password" button and its sheet, shown only to accounts
  /// that sign in with a password.
  final ChangePasswordStrings changePassword;
}

/// Strings for [AccountProfilePage]'s change-password button and sheet.
class ChangePasswordStrings {
  const ChangePasswordStrings({
    required this.button,
    required this.title,
    required this.currentPasswordLabel,
    required this.newPasswordLabel,
    required this.confirmPasswordLabel,
    required this.passwordTooShort,
    required this.passwordsDoNotMatch,
    required this.passwordMustDiffer,
    required this.wrongCurrentPassword,
    required this.saveButton,
    required this.changedMessage,
  });

  final String button;
  final String title;
  final String currentPasswordLabel;
  final String newPasswordLabel;
  final String confirmPasswordLabel;

  /// The new password is under 6 characters (Supabase's default minimum).
  final String passwordTooShort;
  final String passwordsDoNotMatch;

  /// The new password is the same as the current one.
  final String passwordMustDiffer;

  /// The current password the user typed is wrong.
  final String wrongCurrentPassword;
  final String saveButton;

  /// Snackbar once the password is changed.
  final String changedMessage;
}
