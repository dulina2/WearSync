import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/profile_models.dart';
import 'profile_controller.dart';

/// Phase 19 Edit Profile Screen: name, IANA timezone, and optional height/weight.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _timezoneController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  bool _initializedFields = false;
  bool _saving = false;

  static const _commonTimezones = [
    'UTC',
    'America/New_York',
    'America/Los_Angeles',
    'Europe/London',
    'Asia/Singapore',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _timezoneController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _populateOnce(UserProfileDetails details) {
    if (_initializedFields) return;
    _initializedFields = true;
    _nameController.text = details.fullName;
    _timezoneController.text = details.timezone;
    _heightController.text =
        details.heightCm != null ? details.heightCm!.toStringAsFixed(0) : '';
    _weightController.text =
        details.weightKg != null ? details.weightKg!.toStringAsFixed(1) : '';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final height = double.tryParse(_heightController.text.trim());
      final weight = double.tryParse(_weightController.text.trim());

      await ref.read(profileDetailsControllerProvider.notifier).saveProfile(
            UpdateProfileInput(
              fullName: _nameController.text.trim(),
              timezone: _timezoneController.text.trim(),
              heightCm: height,
              weightKg: weight,
            ),
          );

      if (mounted) {
        WearSyncFeedback.showSuccess(context, 'Profile updated.');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to save profile.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileAsync = ref.watch(profileDetailsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: const [
              WearSyncSkeleton(height: 64),
              SizedBox(height: AppSpacing.md),
              WearSyncSkeleton(height: 64),
            ],
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load Profile',
              message: err is AppFailure ? err.message : err.toString(),
              onRetry: () =>
                  ref.read(profileDetailsControllerProvider.notifier).refresh(),
            ),
          ),
          data: (details) {
            _populateOnce(details);
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                children: [
                  WearSyncTextField(
                    label: 'Full Name',
                    controller: _nameController,
                    prefixIcon: Icons.person_outline,
                    validator: (val) {
                      if ((val ?? '').trim().length < 2) {
                        return 'Enter at least 2 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  WearSyncTextField(
                    label: 'Timezone (IANA)',
                    controller: _timezoneController,
                    prefixIcon: Icons.schedule_outlined,
                    validator: (val) {
                      if ((val ?? '').trim().isEmpty) {
                        return 'Timezone is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: _commonTimezones
                        .map(
                          (tz) => ActionChip(
                            label: Text(tz),
                            onPressed: () =>
                                setState(() => _timezoneController.text = tz),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: WearSyncTextField(
                          label: 'Height (cm, opt.)',
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          validator: (val) {
                            final trimmed = (val ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = double.tryParse(trimmed);
                            if (parsed == null || parsed < 50 || parsed > 260) {
                              return '50–260 cm';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: WearSyncTextField(
                          label: 'Weight (kg, opt.)',
                          controller: _weightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (val) {
                            final trimmed = (val ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = double.tryParse(trimmed);
                            if (parsed == null || parsed < 20 || parsed > 350) {
                              return '20–350 kg';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Email: ${details.email}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  WearSyncButton(
                    label: 'Save Profile',
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
