
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_language.dart';
import '../../core/currency/app_currency.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onLogout;

  const ProfileScreen({
    super.key,
    this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color primaryGreen = AppTheme.primaryGreen;
  static const Color gold = AppTheme.gold;
  static const Color backgroundColor = AppTheme.ivory;
  static const Color textColor = AppTheme.textDark;
  static const Color mutedColor = AppTheme.labelSecondary;

  String _name = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _name = AuthService.currentUserName ??
          prefs.getString('profile_name') ??
          l10n.defaultUserName;

      _email = AuthService.currentUserEmail ??
          prefs.getString('profile_email') ??
          l10n.defaultEmail;
    });
  }

  Future<bool> _saveProfile(String name, String email) async {
    final result = await AuthService.updateProfile(
      name: name,
      email: email,
    );

    if (!mounted) return false;

    final l10n = AppLocalizations.of(context)!;

    switch (result) {
      case AuthResult.success:
        setState(() {
          _name = AuthService.currentUserName ?? name.trim();
          _email = AuthService.currentUserEmail ?? email.trim();
        });

        _showMessage(l10n.profileUpdated);
        return true;

      case AuthResult.emailAlreadyRegistered:
        _showMessage('This email address is already in use.');
        return false;

      case AuthResult.invalidCredentials:
        _showMessage(
          'Your session has expired. Please log in again.',
        );
        return false;

      case AuthResult.serverError:
        _showMessage(
          'Profile update failed. Please try again.',
        );
        return false;
    }
  }

  Future<void> _openAuthentication() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AuthEntryScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true && AuthService.isLoggedIn.value) {
      await _loadProfile();
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();

    if (!mounted) return;

    setState(() {
      _name = '';
      _email = '';
    });

    widget.onLogout?.call();
  }

  void _showEditProfileDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return EditProfileDialog(
          initialName: _name,
          initialEmail: _email,
          onSave: _saveProfile,
        );
      },
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;

        return AlertDialog(
          title: Text(l10n.selectLanguage),
          content: ValueListenableBuilder<Locale>(
            valueListenable: AppLanguage.locale,
            builder: (context, currentLocale, child) {
              return RadioGroup<String>(
                groupValue: currentLocale.languageCode,
                onChanged: (value) async {
                  if (value == null) return;

                  await AppLanguage.changeLanguage(value);

                  if (!dialogContext.mounted) return;

                  Navigator.pop(dialogContext);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String>(
                      title: Text(l10n.english),
                      value: 'en',
                    ),
                    RadioListTile<String>(
                      title: Text(l10n.arabic),
                      value: 'ar',
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCurrencyDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;

        return AlertDialog(
          title: Text(l10n.selectCurrency),
          content: ValueListenableBuilder<String>(
            valueListenable: AppCurrency.currency,
            builder: (context, currentCurrency, child) {
              return RadioGroup<String>(
                groupValue: currentCurrency,
                onChanged: (value) async {
                  if (value == null) return;

                  await AppCurrency.changeCurrency(value);

                  if (!dialogContext.mounted) return;

                  Navigator.pop(dialogContext);

                  if (!mounted) return;

                  _showMessage(
                    '${l10n.currency}: ${_currencyName(value, l10n)}',
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String>(
                      title: Text(l10n.currencyUsdName),
                      value: 'USD',
                    ),
                    RadioListTile<String>(
                      title: Text(l10n.currencySypName),
                      value: 'SYP',
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _currencyName(String code, AppLocalizations l10n) {
    switch (code) {
      case 'SYP':
        return l10n.currencySypName;
      default:
        return l10n.currencyUsdName;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.isLoggedIn,
      builder: (context, isLoggedIn, child) {
        return Scaffold(
          backgroundColor: backgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profile,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 32,
                    height: 2,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  const SizedBox(height: 35),
                  if (isLoggedIn)
                    _buildLoggedInProfile(l10n)
                  else
                    _buildGuestProfile(l10n),
                  const SizedBox(height: 32),
                  _buildSettingsOptions(l10n),
                  if (isLoggedIn) ...[
                    const SizedBox(height: 20),
                    _buildLogoutButton(l10n),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGuestProfile(AppLocalizations l10n) {
    return Center(
      child: Column(
        children: [
          Container(
            width: 95,
            height: 95,
            decoration: BoxDecoration(
              color: primaryGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline,
              size: 48,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.guestWelcome,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.guestProfileDescription,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _openAuthentication,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                l10n.loginOrRegister,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.continueExploringAsGuest,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: mutedColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoggedInProfile(AppLocalizations l10n) {
    return Column(
      children: [
        Center(
          child: Column(
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  size: 42,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: mutedColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: textColor.withValues(alpha: 0.07),
            ),
          ),
          child: _buildOption(
            title: l10n.editProfile,
            onTap: _showEditProfileDialog,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsOptions(AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: textColor.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        children: [
          ValueListenableBuilder<Locale>(
            valueListenable: AppLanguage.locale,
            builder: (context, locale, child) {
              final language = locale.languageCode == 'ar'
                  ? l10n.arabic
                  : l10n.english;

              return _buildOption(
                title: '${l10n.language}: $language',
                onTap: _showLanguageDialog,
              );
            },
          ),
          _buildDivider(),
          ValueListenableBuilder<String>(
            valueListenable: AppCurrency.currency,
            builder: (context, currency, child) {
              return _buildOption(
                title:
                    '${l10n.currency}: ${_currencyName(currency, l10n)}',
                onTap: _showCurrencyDialog,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: _logout,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFFB3402F),
          side: BorderSide(
            color: textColor.withValues(alpha: 0.07),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          l10n.logout,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildOption({
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: mutedColor,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Divider(
        height: 1,
        thickness: 1,
        color: textColor.withValues(alpha: 0.08),
      ),
    );
  }
}

class EditProfileDialog extends StatefulWidget {
  final String initialName;
  final String initialEmail;
  final Future<bool> Function(String, String) onSave;

  const EditProfileDialog({
    super.key,
    required this.initialName,
    required this.initialEmail,
    required this.onSave,
  });

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  late final TextEditingController nameController;
  late final TextEditingController emailController;

  final formKey = GlobalKey<FormState>();

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.initialName,
    );

    emailController = TextEditingController(
      text: widget.initialEmail,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.editProfile),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                labelText: l10n.fullName,
                labelStyle: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.w500,
                ),
                hintStyle: const TextStyle(
                  color: AppTheme.labelHint,
                ),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.enterYourName;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                labelText: l10n.emailAddress,
                labelStyle: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.w500,
                ),
                hintStyle: const TextStyle(
                  color: AppTheme.labelHint,
                ),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null ||
                    !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                        .hasMatch(value.trim())) {
                  return l10n.enterValidEmail;
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving
              ? null
              : () {
                  Navigator.pop(context);
                },
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: isSaving
              ? null
              : () async {
                  if (!formKey.currentState!.validate()) return;

                  final name = nameController.text.trim();
                  final email = emailController.text.trim();

                  setState(() {
                    isSaving = true;
                  });

                  final success = await widget.onSave(name, email);

                  if (!context.mounted) return;

                  if (success) {
                    Navigator.of(context).pop();
                  } else {
                    setState(() {
                      isSaving = false;
                    });
                  }
                },
          child: isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(l10n.saveChanges),
        ),
      ],
    );
  }
}
