import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:core_infra/core_infra.dart' show LocaleCubit, ThemeModeCubit, supportedLocales;

import '../../domain/entities/app_user.dart';
import '../controllers/auth_cubit.dart';
import '../controllers/auth_state.dart';
import 'account_profile_page_strings.dart';
import 'reset_password_page.dart' show ResetPasswordPage;

/// The shared account screen — who you're signed in as, an edit sheet for
/// the cross-app identity fields (name, phone), a change-password sheet for
/// accounts that have a password, and sign-out.
///
/// Themed via ambient `Theme.of(context)` exactly like [LoginPage], so each
/// mini-app wraps it in its own theme (and supplies its own [appBar]) rather
/// than this page knowing any one app's colors. Signing out needs no
/// navigation here: the shell's router redirects to `/login` as soon as
/// [AuthCubit] emits.
class AccountProfilePage extends StatelessWidget {
  const AccountProfilePage({
    super.key,
    required this.strings,
    this.appBar,
    this.maxContentWidth = 480,
  });

  final AccountProfilePageStrings strings;
  final PreferredSizeWidget? appBar;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: appBar ?? AppBar(title: Text(strings.title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                _ProfileHeader(user: user, strings: strings),
                const SizedBox(height: 24),
                _ProfileDetailsCard(user: user, strings: strings),
                const SizedBox(height: 16),
                _PreferencesCard(strings: strings),
                const SizedBox(height: 16),
                if (user != null)
                  OutlinedButton.icon(
                    onPressed: () => _showEditSheet(context, user),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(strings.editButton),
                  ),
                if (user != null && user.hasPassword) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showChangePasswordSheet(context),
                    icon: const Icon(Icons.lock_reset_outlined),
                    label: Text(strings.changePassword.button),
                  ),
                ],
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => context.read<AuthCubit>().signOut(),
                  style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                  icon: const Icon(Icons.logout),
                  label: Text(strings.signOutButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditSheet(BuildContext context, AppUser user) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      // Over the whole app — a mini-app's tab navigator can sit under a
      // floating nav bar (Ruay Jung's), which would cover the sheet.
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: context.read<AuthCubit>(),
        child: _EditProfileSheet(user: user, strings: strings),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(strings.savedMessage)));
    }
  }

  Future<void> _showChangePasswordSheet(BuildContext context) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true, // Same reason as the edit sheet.
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: context.read<AuthCubit>(),
        child: _ChangePasswordSheet(strings: strings.changePassword),
      ),
    );
    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(strings.changePassword.changedMessage)));
    }
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.strings});

  final AppUser? user;
  final AccountProfilePageStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final name = user == null || user!.isAnonymous ? strings.guestName : user!.displayName;
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(RegExp(r'\s+')).take(2).map((word) => word[0]).join().toUpperCase();

    return Column(
      children: [
        CircleAvatar(
          radius: 42,
          backgroundColor: colorScheme.primaryContainer,
          foregroundImage: user?.avatarUrl == null ? null : NetworkImage(user!.avatarUrl!),
          child: Text(
            initials,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        if (user?.isAnonymous ?? true) ...[
          const SizedBox(height: 8),
          Chip(label: Text(strings.guestBadge), visualDensity: VisualDensity.compact),
        ],
      ],
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  const _ProfileDetailsCard({required this.user, required this.strings});

  final AppUser? user;
  final AccountProfilePageStrings strings;

  @override
  Widget build(BuildContext context) {
    final createdAt = user?.createdAt;
    final rows = [
      (Icons.mail_outline, strings.emailLabel, user?.email),
      (Icons.phone_outlined, strings.phoneLabel, user?.phone),
      (Icons.location_on_outlined, strings.addressLabel, user?.address),
      (
        Icons.event_outlined,
        strings.memberSinceLabel,
        createdAt == null ? null : MaterialLocalizations.of(context).formatMediumDate(createdAt.toLocal()),
      ),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, (icon, label, value)) in rows.indexed) ...[
            if (index > 0) const Divider(height: 1),
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              subtitle: Text(value == null || value.isEmpty ? strings.notSet : value),
            ),
          ],
        ],
      ),
    );
  }
}

/// Edits the identity fields shared by every mini-app. Address (and its map
/// coordinates) is passed through unchanged — `updateProfile` clears any
/// field passed as `null`, and picking a location is a per-app concern
/// (AimJung's delivery-address picker), not this generic sheet's.
class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.user, required this.strings});

  final AppUser user;
  final AccountProfilePageStrings strings;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _fullNameController = TextEditingController(text: widget.user.fullName ?? '');
  late final _phoneController = TextEditingController(text: widget.user.phone ?? '');
  bool _isSaving = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final authCubit = context.read<AuthCubit>();
    final phone = _phoneController.text.trim();
    final saved = await authCubit.updateProfile(
      fullName: _fullNameController.text.trim(),
      phone: phone.isEmpty ? null : phone,
      address: widget.user.address,
      addressLat: widget.user.addressLat,
      addressLng: widget.user.addressLng,
    );
    if (!mounted) return;

    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _isSaving = false);
      final error = authCubit.state;
      if (error is AuthError) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.editTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _fullNameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: strings.fullNameLabel),
              validator: (value) => value == null || value.trim().isEmpty ? strings.fullNameRequired : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: strings.phoneLabel),
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(strings.saveButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the current password and a new one (twice), then changes it.
/// A wrong current password is shown on that field; any other failure in a
/// snackbar. Pops `true` once changed.
class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet({required this.strings});

  final ChangePasswordStrings strings;

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;
  String? _currentPasswordError;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _currentPasswordError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final strings = widget.strings;
    final error = await context.read<AuthCubit>().changePassword(
          currentPassword: _currentController.text,
          newPassword: _newController.text,
          wrongCurrentPasswordMessage: strings.wrongCurrentPassword,
        );
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
    } else if (error == strings.wrongCurrentPassword) {
      setState(() {
        _isSaving = false;
        _currentPasswordError = error;
      });
    } else {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _currentController,
              obscureText: true,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: strings.currentPasswordLabel,
                errorText: _currentPasswordError,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newController,
              obscureText: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: strings.newPasswordLabel),
              validator: (value) {
                if ((value ?? '').length < ResetPasswordPage.minLength) return strings.passwordTooShort;
                if (value == _currentController.text) return strings.passwordMustDiffer;
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmController,
              obscureText: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: strings.confirmPasswordLabel),
              validator: (value) => value != _newController.text ? strings.passwordsDoNotMatch : null,
              onFieldSubmitted: (_) => _isSaving ? null : _save(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(strings.saveButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Language and appearance — the same app-wide settings every Jung Studio
/// app follows ([LocaleCubit], [ThemeModeCubit], provided at the app root).
class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({required this.strings});

  final AccountProfilePageStrings strings;

  /// Each language in its own name — standard for a language choice.
  static const _languageNames = {'en': 'English', 'th': 'ไทย'};

  String _themeName(ThemeMode mode) => switch (mode) {
        ThemeMode.system => strings.themeSystem,
        ThemeMode.light => strings.themeLight,
        ThemeMode.dark => strings.themeDark,
      };

  static IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.watch<LocaleCubit>().state;
    final themeMode = context.watch<ThemeModeCubit>().state;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              strings.preferencesTitle,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(strings.languageLabel),
            trailing: _Current(_languageNames[locale.languageCode] ?? locale.languageCode),
            onTap: () => _pick<Locale>(
              context,
              title: strings.languageLabel,
              current: locale,
              options: [
                for (final l in supportedLocales)
                  (value: l, label: _languageNames[l.languageCode] ?? l.languageCode, icon: Icons.translate),
              ],
              onSelected: (l) => context.read<LocaleCubit>().setLocale(l),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(_themeIcon(themeMode)),
            title: Text(strings.themeLabel),
            trailing: _Current(_themeName(themeMode)),
            onTap: () => _pick<ThemeMode>(
              context,
              title: strings.themeLabel,
              current: themeMode,
              options: [
                for (final mode in ThemeMode.values) (value: mode, label: _themeName(mode), icon: _themeIcon(mode)),
              ],
              onSelected: (mode) => context.read<ThemeModeCubit>().setThemeMode(mode),
            ),
          ),
        ],
      ),
    );
  }

  /// A short sheet of options with a check on the current one. Opened on
  /// the root navigator so a floating nav bar can't cover it.
  Future<void> _pick<T>(
    BuildContext context, {
    required String title,
    required T current,
    required List<({T value, String label, IconData icon})> options,
    required ValueChanged<T> onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                  child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                for (final option in options)
                  ListTile(
                    leading: Icon(option.icon),
                    title: Text(option.label),
                    trailing: option.value == current ? Icon(Icons.check, color: theme.colorScheme.primary) : null,
                    selected: option.value == current,
                    onTap: () {
                      onSelected(option.value);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Current extends StatelessWidget {
  const _Current(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
      ],
    );
  }
}
