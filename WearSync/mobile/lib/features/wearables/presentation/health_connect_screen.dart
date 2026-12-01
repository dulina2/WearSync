import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/wearable_data_provider.dart';
import 'health_connect_provider.dart';
import 'sync_orchestrator.dart';

/// Phase 13 Android Health Connect setup, permission rationale, and manual sync UI.
class HealthConnectScreen extends ConsumerStatefulWidget {
  const HealthConnectScreen({super.key});

  @override
  ConsumerState<HealthConnectScreen> createState() =>
      _HealthConnectScreenState();
}

class _HealthConnectScreenState extends ConsumerState<HealthConnectScreen> {
  bool _loadingStatus = true;
  bool _isBusy = false;
  HealthConnectAvailability _availability =
      HealthConnectAvailability.unsupportedPlatform;
  WearablePermissionStatus? _permissionStatus;
  WearableSyncReport? _lastReport;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    setState(() => _loadingStatus = true);
    try {
      final provider = ref.read(healthConnectProviderInstance);
      final availability = await provider.checkSdkAvailability();
      final permission = await provider.checkPermissions();
      if (!mounted) return;
      setState(() {
        _availability = availability;
        _permissionStatus = permission;
        _loadingStatus = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStatus = false);
    }
  }

  Future<void> _requestPermissions() async {
    setState(() => _isBusy = true);
    try {
      final provider = ref.read(healthConnectProviderInstance);
      final status = await provider.requestPermissions();
      if (!mounted) return;
      setState(() => _permissionStatus = status);
      if (status.granted) {
        WearSyncFeedback.showSuccess(
          context,
          'Health Connect permissions granted.',
        );
      } else {
        WearSyncFeedback.showError(
          context,
          status.rationale ?? 'Health Connect permission was not granted.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Unable to open Health Connect permissions: $e',
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _installHealthConnect() async {
    setState(() => _isBusy = true);
    try {
      await ref.read(healthConnectProviderInstance).launchInstallPrompt();
      if (!mounted) return;
      await _refreshStatus();
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Open Google Play Store and install "Health Connect by Android".',
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _syncWindow({required int hours}) async {
    setState(() => _isBusy = true);
    try {
      final report =
          await ref.read(wearableSyncOrchestratorProvider).syncFromProvider(
                providerId: 'health_connect',
                window: WearableSyncWindow.lastHours(hours),
              );
      if (!mounted) return;
      setState(() => _lastReport = report);
      WearSyncFeedback.showSuccess(
        context,
        report.message ?? 'Health Connect sync complete.',
      );
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Failed to synchronize records from Health Connect.',
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final granted = _permissionStatus?.granted ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Android Health Connect')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshStatus,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              // Permission Rationale Card
              WearSyncCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.health_and_safety_outlined,
                          color: isDark
                              ? AppColors.secondaryDark
                              : AppColors.secondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Why WearSync Requests Health Connect',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'WearSync requests read-only access to Steps, Distance, Active Calories, Heart Rate, Sleep, and Workouts synced by your watch vendor app. You can revoke access anytime in Android Settings. ${AppConstants.healthDisclaimer}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_loadingStatus)
                const WearSyncSkeleton(height: 140)
              else ...[
                _AvailabilityCard(
                  availability: _availability,
                  granted: granted,
                  rationale: _permissionStatus?.rationale,
                  isBusy: _isBusy,
                  onInstall: _installHealthConnect,
                  onRequestPermissions: _requestPermissions,
                  onSync24Hours: () => _syncWindow(hours: 24),
                  onSync7Days: () => _syncWindow(hours: 24 * 7),
                ),
                if (_lastReport != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  WearSyncCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Last Health Connect Sync',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        DataSourceLabel(
                          provenance: _lastReport!.provenance,
                          syncedAtLabel: DateFormat('MMM d, HH:mm')
                              .format(_lastReport!.syncedAt.toLocal()),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Inserted: ${_lastReport!.insertedCount} · Skipped duplicates: ${_lastReport!.skippedDuplicates}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({
    required this.availability,
    required this.granted,
    required this.rationale,
    required this.isBusy,
    required this.onInstall,
    required this.onRequestPermissions,
    required this.onSync24Hours,
    required this.onSync7Days,
  });

  final HealthConnectAvailability availability;
  final bool granted;
  final String? rationale;
  final bool isBusy;
  final VoidCallback onInstall;
  final VoidCallback onRequestPermissions;
  final VoidCallback onSync24Hours;
  final VoidCallback onSync7Days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (statusLabel, statusColor, icon) = switch (availability) {
      HealthConnectAvailability.available => granted
          ? (
              'Connected & Authorized',
              isDark ? AppColors.secondaryDark : AppColors.secondary,
              Icons.check_circle_outline,
            )
          : (
              'Available — Permission Needed',
              theme.colorScheme.primary,
              Icons.privacy_tip_outlined,
            ),
      HealthConnectAvailability.needsInstallOrUpdate => (
          'Health Connect App Required',
          isDark ? AppColors.accentDark : AppColors.warningLight,
          Icons.download_outlined,
        ),
      HealthConnectAvailability.unsupportedPlatform => (
          'Android Device Required',
          theme.colorScheme.onSurfaceVariant,
          Icons.info_outline,
        ),
    };

    return WearSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: statusColor),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  statusLabel,
                  style: theme.textTheme.titleMedium?.copyWith(color: statusColor),
                ),
              ),
            ],
          ),
          if (rationale != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(rationale!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          if (availability == HealthConnectAvailability.needsInstallOrUpdate)
            WearSyncButton(
              label: 'Install / Update Health Connect',
              icon: Icons.download_outlined,
              isLoading: isBusy,
              onPressed: onInstall,
            )
          else if (availability == HealthConnectAvailability.available && !granted)
            WearSyncButton(
              label: 'Grant Health Connect Permissions',
              icon: Icons.verified_user_outlined,
              isLoading: isBusy,
              onPressed: onRequestPermissions,
            )
          else if (availability == HealthConnectAvailability.available && granted)
            Column(
              children: [
                WearSyncButton(
                  label: 'Sync Last 24 Hours',
                  icon: Icons.sync_outlined,
                  isLoading: isBusy,
                  onPressed: onSync24Hours,
                ),
                const SizedBox(height: AppSpacing.sm),
                WearSyncButton(
                  label: 'Sync Last 7 Days',
                  variant: WearSyncButtonVariant.outlined,
                  isLoading: isBusy,
                  onPressed: onSync7Days,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
