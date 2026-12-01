import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/form_validators.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_controller.dart';

/// Combined Forgot Password & Reset Password flow.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _requestFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _resetStepActive = false;
  String? _statusMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    if (!(_requestFormKey.currentState?.validate() ?? false)) return;

    final message = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordReset(_emailController.text.trim());

    if (!mounted) return;
    if (message != null) {
      setState(() {
        _statusMessage = message;
        _resetStepActive = true;
      });
    }
  }

  Future<void> _submitNewPassword() async {
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(authControllerProvider.notifier).resetPassword(
          token: _tokenController.text.trim(),
          newPassword: _newPasswordController.text,
        );

    if (!mounted) return;
    if (success) {
      WearSyncFeedback.showSuccess(
        context,
        'Password updated. You can now sign in with your new password.',
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _resetStepActive
                        ? 'Enter Reset Token'
                        : 'Forgot your password?',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _resetStepActive
                        ? 'Paste the reset token sent to your email and choose a strong new password.'
                        : 'Enter your registered email address and we will send password reset instructions.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_statusMessage != null) ...[
                    WearSyncCard(
                      child: Text(
                        _statusMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (authState.errorMessage != null) ...[
                    WearSyncErrorView(
                      title: 'Reset Failed',
                      message: authState.errorMessage!,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  WearSyncCard(
                    child: _resetStepActive
                        ? Form(
                            key: _resetFormKey,
                            child: Column(
                              children: [
                                WearSyncTextField(
                                  label: 'Reset Token',
                                  controller: _tokenController,
                                  hintText: 'Paste reset token',
                                  prefixIcon: Icons.key_outlined,
                                  enabled: !authState.isLoading,
                                  validator: FormValidators.validateResetCode,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                WearSyncTextField(
                                  label: 'New Password',
                                  controller: _newPasswordController,
                                  hintText: 'Min 8 chars, upper, lower & digit',
                                  prefixIcon: Icons.lock_outline,
                                  isPassword: true,
                                  enabled: !authState.isLoading,
                                  validator: FormValidators.validatePassword,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                WearSyncTextField(
                                  label: 'Confirm New Password',
                                  controller: _confirmPasswordController,
                                  hintText: 'Re-enter new password',
                                  prefixIcon: Icons.lock_outline,
                                  isPassword: true,
                                  enabled: !authState.isLoading,
                                  validator: (val) =>
                                      FormValidators.validateConfirmPassword(
                                    val,
                                    _newPasswordController.text,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                WearSyncButton(
                                  label: 'Update Password',
                                  isLoading: authState.isLoading,
                                  onPressed: _submitNewPassword,
                                ),
                              ],
                            ),
                          )
                        : Form(
                            key: _requestFormKey,
                            child: Column(
                              children: [
                                WearSyncTextField(
                                  label: 'Registered Email',
                                  controller: _emailController,
                                  hintText: 'alex@example.com',
                                  prefixIcon: Icons.mail_outline,
                                  keyboardType: TextInputType.emailAddress,
                                  enabled: !authState.isLoading,
                                  validator: FormValidators.validateEmail,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                WearSyncButton(
                                  label: 'Send Reset Instructions',
                                  isLoading: authState.isLoading,
                                  onPressed: _requestReset,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                TextButton(
                                  onPressed: authState.isLoading
                                      ? null
                                      : () => setState(
                                          () => _resetStepActive = true),
                                  child: const Text('Already have a reset token?'),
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
