import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../controllers/auth_cubit.dart';
import '../controllers/auth_state.dart';
import 'login_page_strings.dart';

/// The one shared sign-in/sign-up screen every mini-app reuses. Deliberately
/// themed via ambient `Theme.of(context)` rather than any one app's static
/// color constants, so each mini-app's own `ThemeData` (built via
/// `design_system`'s `buildAppTheme`) drives how this page looks — [appName]/
/// [appIcon] and [strings] are the only per-app customization points,
/// supplied by the caller rather than hardcoded here.
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.appName,
    this.appIcon = Icons.storefront_outlined,
    this.appLogo,
    this.maxContentWidth = 480,
    required this.strings,
    this.onBack,
    this.showContinueAsGuest = true,
  });

  final String appName;
  final IconData appIcon;

  /// The app's own logo artwork; shown in place of [appIcon] when set.
  final ImageProvider? appLogo;
  final double maxContentWidth;
  final LoginPageStrings strings;

  /// Shows a back arrow at the top-left when set, e.g. to return to the app
  /// picker the user came from.
  final VoidCallback? onBack;

  /// Off when the user is already a guest and came here to sign in.
  final bool showContinueAsGuest;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSignUp = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _isSubmitting = true);
    await action();
    if (mounted) setState(() => _isSubmitting = false);
  }

  void _submitEmailPassword(AuthCubit authCubit) {
    if (_isSignUp && !_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!_isSignUp) {
      _run(() => authCubit.signInWithEmailPassword(email, password));
      return;
    }

    _run(() async {
      final needsConfirmation = await authCubit.signUpWithEmailPassword(
        email,
        password,
        fullName: _fullNameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
      );
      if (needsConfirmation && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.strings.confirmEmailSent)));
      }
    });
  }

  /// Asks which email to send a reset link to (pre-filled from the sign-in
  /// form), sends it, and confirms or reports the error in a snackbar.
  Future<void> _forgotPassword(AuthCubit authCubit) async {
    final email = await showDialog<String>(
      context: context,
      builder: (context) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        strings: widget.strings,
      ),
    );
    if (email == null || !mounted) return;

    String? error;
    await _run(() async => error = await authCubit.sendPasswordResetEmail(email));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? widget.strings.resetLinkSent)));
  }

  @override
  Widget build(BuildContext context) {
    final authCubit = context.read<AuthCubit>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = widget.strings;

    return Scaffold(
      appBar: widget.onBack == null
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: BackButton(onPressed: widget.onBack),
            ),
      body: BlocListener<AuthCubit, AppAuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxContentWidth),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.appLogo case final logo?)
                        Center(
                          child: Image(
                            image: logo,
                            width: 112,
                            height: 112,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        )
                      else
                        Icon(widget.appIcon, size: 56, color: colorScheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        widget.appName,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isSignUp ? strings.signUpSubtitle : strings.signInSubtitle,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 32),
                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _fullNameController,
                          decoration: InputDecoration(
                            labelText: strings.fullNameLabel,
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty) ? strings.fullNameRequired : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: strings.phoneLabel,
                            prefixIcon: const Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: strings.addressLabel,
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: strings.emailLabel,
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: strings.passwordLabel,
                          prefixIcon: const Icon(Icons.lock_outline),
                        ),
                      ),
                      if (!_isSignUp)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: _isSubmitting ? null : () => _forgotPassword(authCubit),
                            child: Text(strings.forgotPasswordButton),
                          ),
                        )
                      else
                        const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: _isSubmitting ? null : () => _submitEmailPassword(authCubit),
                        child: _isSubmitting
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimary),
                              )
                            : Text(_isSignUp ? strings.createAccountButton : strings.signInButton),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _isSubmitting ? null : () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(_isSignUp ? strings.toggleToSignIn : strings.toggleToSignUp),
                      ),
                      if (widget.showContinueAsGuest) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _isSubmitting ? null : () => _run(authCubit.signInAnonymously),
                          child: Text(strings.continueAsGuest),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail, required this.strings});

  final String initialEmail;
  final LoginPageStrings strings;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_emailController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.forgotPasswordTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.forgotPasswordMessage),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.send,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: strings.emailLabel,
                prefixIcon: const Icon(Icons.email_outlined),
              ),
              validator: (value) => (value == null || value.trim().isEmpty) ? strings.emailRequired : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancelButton),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(strings.sendResetLinkButton),
        ),
      ],
    );
  }
}
