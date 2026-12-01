import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/goal_models.dart';
import 'goals_controller.dart';

/// Phase 17 Activity Goals CRUD & Real-Progress Screen.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final goalsAsync = ref.watch(goalsControllerProvider);
    final controller = ref.read(goalsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Goals'),
        actions: [
          IconButton(
            tooltip: 'Notification Reminders',
            onPressed: () => context.push(AppRoutes.notifications),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'New Goal',
            onPressed: () => _showGoalFormSheet(context, controller),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              WearSyncButton(
                label: 'Create New Goal',
                icon: Icons.flag_outlined,
                onPressed: () => _showGoalFormSheet(context, controller),
              ),
              const SizedBox(height: AppSpacing.md),
              goalsAsync.when(
                loading: () => Column(
                  children: const [
                    WearSyncSkeleton(height: 112),
                    SizedBox(height: AppSpacing.sm),
                    WearSyncSkeleton(height: 112),
                  ],
                ),
                error: (err, _) => WearSyncErrorView(
                  title: 'Unable to Load Goals',
                  message: err is AppFailure ? err.message : err.toString(),
                  onRetry: controller.refresh,
                ),
                data: (goals) {
                  if (goals.isEmpty) {
                    return WearSyncEmptyView(
                      icon: Icons.flag_outlined,
                      title: 'No Goals Configured Yet',
                      message:
                          'Set daily or weekly targets for steps, active minutes, distance, or sleep.',
                      actionLabel: 'Create First Goal',
                      onAction: () => _showGoalFormSheet(context, controller),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final goal in goals) ...[
                        _GoalCard(
                          goal: goal,
                          onToggleActive: () async {
                            try {
                              await controller.updateGoal(
                                goal.id,
                                UpdateGoalInput(isActive: !goal.isActive),
                              );
                            } catch (e) {
                              if (context.mounted) {
                                WearSyncFeedback.showError(
                                  context,
                                  e is AppFailure
                                      ? e.message
                                      : 'Unable to update goal.',
                                );
                              }
                            }
                          },
                          onEdit: () => _showGoalFormSheet(
                            context,
                            controller,
                            existing: goal,
                          ),
                          onDelete: () async {
                            try {
                              await controller.deleteGoal(goal.id);
                              if (context.mounted) {
                                WearSyncFeedback.showSuccess(
                                  context,
                                  'Goal removed.',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                WearSyncFeedback.showError(
                                  context,
                                  e is AppFailure
                                      ? e.message
                                      : 'Unable to delete goal.',
                                );
                              }
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Progress reflects synced wearable and manual activity records only.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  final ActivityGoalItem goal;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = goal.isActive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return WearSyncCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${goal.period.displayLabel} ${goal.goalType.displayLabel}',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${goal.formatValue(goal.currentValue)} / ${goal.formatValue(goal.targetValue)} (${goal.progressPercent}%)',
                      style: AppTypography.tabularNumbers(
                        theme.textTheme.bodyMedium!,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: goal.isActive,
                onChanged: (_) => onToggleActive(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: LinearProgressIndicator(
              value: goal.progressRatio.clamp(0.0, 1.0),
              minHeight: 8,
              color: color,
              backgroundColor: theme.colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                label: Text(
                  'Delete',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showGoalFormSheet(
  BuildContext context,
  GoalsController controller, {
  ActivityGoalItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _GoalFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _GoalFormSheet extends StatefulWidget {
  const _GoalFormSheet({
    required this.controller,
    this.existing,
  });

  final GoalsController controller;
  final ActivityGoalItem? existing;

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late ActivityGoalType _goalType;
  late ActivityGoalPeriod _period;
  late final TextEditingController _targetController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _goalType = widget.existing?.goalType ?? ActivityGoalType.steps;
    _period = widget.existing?.period ?? ActivityGoalPeriod.daily;
    _targetController = TextEditingController(
      text: (widget.existing?.targetValue ?? 10000).toString(),
    );
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final target = int.parse(_targetController.text.trim());
      if (widget.existing == null) {
        await widget.controller.createGoal(
          CreateGoalInput(
            goalType: _goalType,
            targetValue: target,
            period: _period,
          ),
        );
      } else {
        await widget.controller.updateGoal(
          widget.existing!.id,
          UpdateGoalInput(
            targetValue: target,
            period: _period,
          ),
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
        WearSyncFeedback.showSuccess(
          context,
          widget.existing == null ? 'Goal created.' : 'Goal updated.',
        );
      }
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to save goal.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEdit ? 'Edit Goal' : 'Create Activity Goal',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              if (!isEdit) ...[
                Text('Metric', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: ActivityGoalType.values.map((t) {
                    return ChoiceChip(
                      label: Text(t.displayLabel),
                      selected: _goalType == t,
                      onSelected: (_) {
                        setState(() {
                          _goalType = t;
                          _targetController.text = switch (t) {
                            ActivityGoalType.steps => '10000',
                            ActivityGoalType.activeMinutes => '45',
                            ActivityGoalType.distanceMeters => '5000',
                            ActivityGoalType.sleepMinutes => '450',
                          };
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text('Period', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<ActivityGoalPeriod>(
                segments: ActivityGoalPeriod.values
                    .map(
                      (p) => ButtonSegment<ActivityGoalPeriod>(
                        value: p,
                        label: Text(p.displayLabel),
                      ),
                    )
                    .toList(),
                selected: {_period},
                onSelectionChanged: (sel) =>
                    setState(() => _period = sel.first),
              ),
              const SizedBox(height: AppSpacing.md),
              WearSyncTextField(
                label: 'Target (${_goalType.unitLabel})',
                controller: _targetController,
                keyboardType: TextInputType.number,
                validator: (val) {
                  final parsed = int.tryParse((val ?? '').trim());
                  if (parsed == null || parsed < 1 || parsed > 1000000) {
                    return 'Enter a target between 1 and 1,000,000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              WearSyncButton(
                label: isEdit ? 'Save Changes' : 'Save Goal',
                isLoading: _saving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
