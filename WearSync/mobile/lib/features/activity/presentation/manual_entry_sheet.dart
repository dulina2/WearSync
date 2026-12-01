import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/activity_models.dart';
import 'activity_controller.dart';

/// Opens a rounded Material 3 bottom sheet for logging manual step/distance activity.
Future<void> showManualActivitySheet(BuildContext context) {
  return showWearSyncBottomSheet<void>(
    context,
    title: 'Log Manual Activity',
    child: const _ManualActivityForm(),
  );
}

/// Opens a rounded Material 3 bottom sheet for logging a manual workout session.
Future<void> showManualWorkoutSheet(BuildContext context) {
  return showWearSyncBottomSheet<void>(
    context,
    title: 'Log Workout',
    child: const _ManualWorkoutForm(),
  );
}

class _ManualActivityForm extends ConsumerStatefulWidget {
  const _ManualActivityForm();

  @override
  ConsumerState<_ManualActivityForm> createState() =>
      _ManualActivityFormState();
}

class _ManualActivityFormState extends ConsumerState<_ManualActivityForm> {
  final _formKey = GlobalKey<FormState>();
  final _stepsController = TextEditingController(text: '2500');
  final _distanceKmController = TextEditingController(text: '1.8');
  final _minutesController = TextEditingController(text: '25');
  final _caloriesController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _stepsController.dispose();
    _distanceKmController.dispose();
    _minutesController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final steps = int.tryParse(_stepsController.text.trim()) ?? 0;
    final distanceKm = double.tryParse(_distanceKmController.text.trim()) ?? 0;
    final minutes = int.tryParse(_minutesController.text.trim()) ?? 1;
    final calories = double.tryParse(_caloriesController.text.trim());

    final endAt = DateTime.now().toUtc();
    final startAt = endAt.subtract(Duration(minutes: minutes));

    setState(() => _submitting = true);
    try {
      final created = await ref
          .read(activityHistoryControllerProvider.notifier)
          .logManualActivity(
            CreateManualActivityInput(
              steps: steps,
              distanceMeters: distanceKm * 1000,
              activeMinutes: minutes,
              caloriesKcal: calories,
              recordedStartAt: startAt,
              recordedEndAt: endAt,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      WearSyncFeedback.showSuccess(
        context,
        created.id.startsWith('queued-')
            ? 'Offline mode: activity queued for automatic sync.'
            : 'Manual activity logged (${DataProvenance.manual.displayLabel}).',
      );
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, 'Failed to save manual activity.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DataSourceLabel(provenance: DataProvenance.manual),
          const SizedBox(height: AppSpacing.md),
          WearSyncTextField(
            label: 'Steps',
            controller: _stepsController,
            keyboardType: TextInputType.number,
            validator: (v) {
              final val = int.tryParse((v ?? '').trim());
              if (val == null || val < 0 || val > 250000) {
                return 'Enter steps between 0 and 250,000';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: WearSyncTextField(
                  label: 'Distance (km)',
                  controller: _distanceKmController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final val = double.tryParse((v ?? '').trim());
                    if (val == null || val < 0 || val > 500) {
                      return 'Invalid km';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: WearSyncTextField(
                  label: 'Active Minutes',
                  controller: _minutesController,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final val = int.tryParse((v ?? '').trim());
                    if (val == null || val < 1 || val > 1440) {
                      return '1–1440 mins';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          WearSyncTextField(
            label: 'Calories Burned (optional kcal)',
            hintText: 'e.g. 140',
            controller: _caloriesController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.md),
          WearSyncButton(
            label: 'Save Activity Entry',
            icon: Icons.check_circle_outline,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _ManualWorkoutForm extends ConsumerStatefulWidget {
  const _ManualWorkoutForm();

  @override
  ConsumerState<_ManualWorkoutForm> createState() => _ManualWorkoutFormState();
}

class _ManualWorkoutFormState extends ConsumerState<_ManualWorkoutForm> {
  final _formKey = GlobalKey<FormState>();
  final _durationController = TextEditingController(text: '35');
  final _distanceKmController = TextEditingController();
  final _avgHrController = TextEditingController();
  String _workoutType = 'Walking';
  bool _submitting = false;

  static const _workoutTypes = [
    'Walking',
    'Running',
    'Cycling',
    'Strength Training',
    'Yoga',
    'Hiking',
    'Other',
  ];

  @override
  void dispose() {
    _durationController.dispose();
    _distanceKmController.dispose();
    _avgHrController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final duration = int.tryParse(_durationController.text.trim()) ?? 30;
    final distanceKm = double.tryParse(_distanceKmController.text.trim());
    final avgHr = int.tryParse(_avgHrController.text.trim());
    final endedAt = DateTime.now().toUtc();
    final startedAt = endedAt.subtract(Duration(minutes: duration));

    setState(() => _submitting = true);
    try {
      final created = await ref
          .read(activityHistoryControllerProvider.notifier)
          .logManualWorkout(
            CreateManualWorkoutInput(
              workoutType: _workoutType,
              durationMinutes: duration,
              distanceMeters: distanceKm != null ? distanceKm * 1000 : null,
              avgHeartRate: avgHr,
              startedAt: startedAt,
              endedAt: endedAt,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      WearSyncFeedback.showSuccess(
        context,
        created.id.startsWith('queued-')
            ? 'Offline mode: $_workoutType workout queued for sync.'
            : '$_workoutType workout logged.',
      );
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, 'Failed to save workout.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DataSourceLabel(provenance: DataProvenance.manual),
          const SizedBox(height: AppSpacing.md),
          Text('Workout Type', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            value: _workoutType,
            decoration: const InputDecoration(),
            items: _workoutTypes
                .map(
                  (t) => DropdownMenuItem(value: t, child: Text(t)),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _workoutType = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: WearSyncTextField(
                  label: 'Duration (min)',
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final val = int.tryParse((v ?? '').trim());
                    if (val == null || val < 1 || val > 1440) {
                      return '1–1440 mins';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: WearSyncTextField(
                  label: 'Distance (km)',
                  hintText: 'Optional',
                  controller: _distanceKmController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          WearSyncTextField(
            label: 'Average Heart Rate (optional BPM)',
            hintText: '25–250',
            controller: _avgHrController,
            keyboardType: TextInputType.number,
            validator: (v) {
              final raw = (v ?? '').trim();
              if (raw.isEmpty) return null;
              final val = int.tryParse(raw);
              if (val == null || val < 25 || val > 250) {
                return 'Enter BPM between 25 and 250';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          WearSyncButton(
            label: 'Save Workout',
            icon: Icons.fitness_center_outlined,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
