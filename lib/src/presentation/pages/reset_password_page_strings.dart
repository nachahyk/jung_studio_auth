/// Every translatable string [ResetPasswordPage] shows, supplied already
/// localized by the caller (see [LoginPageStrings] for why this package
/// owns no translations of its own).
class ResetPasswordPageStrings {
  const ResetPasswordPageStrings({
    required this.title,
    required this.subtitle,
    required this.newPasswordLabel,
    required this.confirmPasswordLabel,
    required this.passwordTooShort,
    required this.passwordsDoNotMatch,
    required this.saveButton,
    required this.passwordUpdated,
  });

  final String title;
  final String subtitle;
  final String newPasswordLabel;
  final String confirmPasswordLabel;

  /// Shown when the new password is under [ResetPasswordPage.minLength]
  /// characters.
  final String passwordTooShort;
  final String passwordsDoNotMatch;
  final String saveButton;

  /// Snackbar once the new password is saved.
  final String passwordUpdated;
}
