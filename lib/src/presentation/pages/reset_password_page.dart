import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../controllers/auth_cubit.dart';
import 'reset_password_page_strings.dart';

/// Where a user lands after following a password-reset email: they're
/// already signed in (as [AuthPasswordRecovery]) and choose a new password
/// here. Saving it ends the recovery, which the caller's router should take
/// as the cue to move on. Themed like [LoginPage], from the ambient `Theme`.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    super.key,
    required this.appName,
    this.appIcon = Icons.storefront_outlined,
    this.maxContentWidth = 480,
    required this.strings,
  });

  /// Supabase's default minimum password length.
  static const minLength = 6;

  final String appName;
  final IconData appIcon;
  final double maxContentWidth;
  final ResetPasswordPageStrings strings;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Captured before the await: on success the router may replace this
    // page, and the snackbar should still show on whatever comes next.
    final messenger = ScaffoldMessenger.of(context);
    final authCubit = context.read<AuthCubit>();

    setState(() => _isSubmitting = true);
    final error = await authCubit.updatePassword(_passwordController.text);
    if (mounted) setState(() => _isSubmitting = false);
    messenger.showSnackBar(SnackBar(content: Text(error ?? widget.strings.passwordUpdated)));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = widget.strings;

    return Scaffold(
      body: SafeArea(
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
                    Icon(widget.appIcon, size: 56, color: colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(widget.appName, textAlign: TextAlign.center, style: textTheme.headlineSmall),
                    const SizedBox(height: 24),
                    Text(strings.title, textAlign: TextAlign.center, style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(strings.subtitle, textAlign: TextAlign.center, style: textTheme.bodyMedium),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: strings.newPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (value) =>
                          (value ?? '').length < ResetPasswordPage.minLength ? strings.passwordTooShort : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmController,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _isSubmitting ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: strings.confirmPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (value) => value != _passwordController.text ? strings.passwordsDoNotMatch : null,
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimary),
                            )
                          : Text(strings.saveButton),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
