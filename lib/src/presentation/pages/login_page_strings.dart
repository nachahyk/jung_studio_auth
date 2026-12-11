/// Every translatable string [LoginPage] shows. `packages/auth` has no l10n
/// of its own (it can't depend on any one app's generated `AppLocalizations`
/// class, and a second mini-app would have a different one entirely) — the
/// caller supplies already-localized strings, so this shared page stays
/// fully translatable without this package needing to own translations.
class LoginPageStrings {
  const LoginPageStrings({
    required this.signInSubtitle,
    required this.signUpSubtitle,
    required this.fullNameLabel,
    required this.fullNameRequired,
    required this.phoneLabel,
    required this.addressLabel,
    required this.emailLabel,
    required this.passwordLabel,
    required this.signInButton,
    required this.createAccountButton,
    required this.toggleToSignUp,
    required this.toggleToSignIn,
    required this.orDivider,
    required this.continueWithGoogle,
    required this.continueAsGuest,
    required this.confirmEmailSent,
    required this.forgotPasswordButton,
    required this.forgotPasswordTitle,
    required this.forgotPasswordMessage,
    required this.emailRequired,
    required this.sendResetLinkButton,
    required this.cancelButton,
    required this.resetLinkSent,
  });

  final String signInSubtitle;
  final String signUpSubtitle;
  final String fullNameLabel;
  final String fullNameRequired;
  final String phoneLabel;
  final String addressLabel;
  final String emailLabel;
  final String passwordLabel;
  final String signInButton;
  final String createAccountButton;
  final String toggleToSignUp;
  final String toggleToSignIn;
  final String orDivider;
  final String continueWithGoogle;
  final String continueAsGuest;
  final String confirmEmailSent;

  /// The "Forgot password?" link under the password field (sign-in only).
  final String forgotPasswordButton;

  /// Title of the dialog that asks which email to send a reset link to.
  final String forgotPasswordTitle;

  /// Explains what the reset dialog does, above its email field.
  final String forgotPasswordMessage;

  /// Shown under the reset dialog's email field when it's left empty.
  final String emailRequired;
  final String sendResetLinkButton;
  final String cancelButton;

  /// Confirmation once the reset email is sent. Shouldn't promise that an
  /// account exists: Supabase reports success for unknown addresses too.
  final String resetLinkSent;
}
