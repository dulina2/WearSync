import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/form_validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/auth_models.dart';
import 'auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _timezoneController = TextEditingController(text: 'UTC');

  DateTime? _dateOfBirth;
  bool _privacyConsent = false;
  bool _showConsentError = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 13, now.month, now.day),
    );
    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_privacyConsent) {
      setState(() => _showConsentError = true);
    }
    if (!formValid || !_privacyConsent) {
      return;
    }

    final trimmedTimezone = _timezoneController.text.trim();
    final request = RegisterRequest(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      privacyConsentAccepted: _privacyConsent,
      dateOfBirth: _dateOfBirth,
      timezone: trimmedTimezone.isEmpty ? 'UTC' : trimmedTimezone,
    );

    final success =
        await ref.read(authControllerProvider.notifier).register(request);

    if (!mounted) return;
    if (success) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Join WearSync',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Set up your account. Date of birth and timezone remain optional.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (authState.errorMessage != null) ...[
                    WearSyncErrorView(
                      title: 'Registration Error',
                      message: authState.errorMessage!,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  WearSyncCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WearSyncTextField(
                            label: 'Full Name',
                            controller: _fullNameController,
                            hintText: 'Alex Morgan',
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            validator: FormValidators.validateFullName,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          WearSyncTextField(
                            label: 'Email',
                            controller: _emailController,
                            hintText: 'alex@example.com',
                            prefixIcon: Icons.mail_outline,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            validator: FormValidators.validateEmail,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          WearSyncTextField(
                            label: 'Password',
                            controller: _passwordController,
                            hintText: 'Min 8 chars, upper, lower & digit',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            validator: FormValidators.validatePassword,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          WearSyncTextField(
                            label: 'Confirm Password',
                            controller: _confirmPasswordController,
                            hintText: 'Re-enter your password',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            validator: (val) =>
                                FormValidators.validateConfirmPassword(
                              val,
                              _passwordController.text,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Date of Birth (Optional)',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          OutlinedButton.icon(
                            onPressed:
                                authState.isLoading ? null : _pickDateOfBirth,
                            icon: const Icon(Icons.calendar_today_outlined, size: 18),
                            label: Text(
                              _dateOfBirth == null
                                  ? 'Select date of birth'
                                  : DateFormat.yMMMd().format(_dateOfBirth!),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          WearSyncTextField(
                            label: 'Preferred Timezone (Optional)',
                            controller: _timezoneController,
                            hintText: 'e.g. America/Los_Angeles or UTC',
                            prefixIcon: Icons.public_outlined,
                            enabled: !authState.isLoading,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _privacyConsent,
                            onChanged: authState.isLoading
                                ? null
                                : (val) => setState(() {
                                      _privacyConsent = val ?? false;
                                      if (_privacyConsent) {
                                        _showConsentError = false;
                                      }
                                    }),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              'I accept the WearSync Privacy Policy and understand health metrics are informational only.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (_showConsentError)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: Text(
                                'Privacy consent is required to create an account.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          WearSyncButton(
                            label: 'Create Account',
                            isLoading: authState.isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
