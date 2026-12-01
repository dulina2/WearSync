import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'wearsync_button.dart';
import 'wearsync_card.dart';

/// Animated skeleton placeholder matching card and text geometry.
class WearSyncSkeleton extends StatefulWidget {
  const WearSyncSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = AppRadii.sm,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<WearSyncSkeleton> createState() => _WearSyncSkeletonState();
}

class _WearSyncSkeletonState extends State<WearSyncSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations != _reducedMotion) {
      _reducedMotion = disableAnimations;
    }
    if (_reducedMotion) {
      _controller.stop();
      _controller.value = 0.7;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? AppColors.borderDark : AppColors.borderLight;

    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
    );

    if (_reducedMotion) {
      return ExcludeSemantics(
        child: Opacity(opacity: 0.72, child: box),
      );
    }

    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 0.9).animate(_controller),
        child: box,
      ),
    );
  }
}

/// Clean empty state with actionable CTA.
class WearSyncEmptyView extends StatelessWidget {
  const WearSyncEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: theme.colorScheme.primary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            WearSyncButton(
              label: actionLabel!,
              onPressed: onAction,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Actionable error view with retry button.
class WearSyncErrorView extends StatelessWidget {
  const WearSyncErrorView({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 36, color: theme.colorScheme.error),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            WearSyncButton(
              label: 'Retry',
              icon: Icons.refresh,
              onPressed: onRetry,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Non-intrusive banner displayed when device connectivity is offline or when
/// queued operations are waiting for retry.
class WearSyncOfflineBanner extends StatelessWidget {
  const WearSyncOfflineBanner({
    super.key,
    this.onRetrySync,
    this.isOffline = true,
    this.pendingCount = 0,
    this.isSyncing = false,
  });

  final VoidCallback? onRetrySync;
  final bool isOffline;
  final int pendingCount;
  final bool isSyncing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statusColor = isOffline
        ? (isDark ? AppColors.accentDark : AppColors.warningLight)
        : (isDark ? AppColors.primaryDark : AppColors.primary);

    final String message;
    if (isSyncing) {
      message =
          'Syncing $pendingCount queued ${pendingCount == 1 ? 'record' : 'records'}...';
    } else if (isOffline && pendingCount > 0) {
      message =
          'Offline mode. $pendingCount queued ${pendingCount == 1 ? 'update' : 'updates'} will sync when reconnected.';
    } else if (isOffline) {
      message =
          'Offline mode. Showing cached records; new logs will sync later.';
    } else {
      message =
          '$pendingCount queued ${pendingCount == 1 ? 'record' : 'records'} waiting to sync.';
    }

    return Semantics(
      liveRegion: true,
      label: message,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: statusColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.cloud_off_outlined : Icons.sync_outlined,
              size: 18,
              color: statusColor,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (onRetrySync != null && !isSyncing)
              TextButton(
                onPressed: onRetrySync,
                child: Text(isOffline ? 'Retry' : 'Sync Now'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Explicit inline attribution showing whether data is BLE, Health Connect,
/// HealthKit, Manual, or Demonstration Data.
class DataSourceLabel extends StatelessWidget {
  const DataSourceLabel({
    super.key,
    required this.provenance,
    this.syncedAtLabel,
  });

  final DataProvenance provenance;
  final String? syncedAtLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDemo = provenance == DataProvenance.demo;
    final textColor = isDemo
        ? theme.colorScheme.tertiary
        : theme.colorScheme.onSurfaceVariant;

    final label = syncedAtLabel != null
        ? 'Source: ${provenance.displayLabel} · $syncedAtLabel'
        : 'Source: ${provenance.displayLabel}';

    return Text(
      label,
      style: theme.textTheme.bodySmall?.copyWith(color: textColor),
    );
  }
}

/// Helper for consistent success and error snackbar feedback.
abstract final class WearSyncFeedback {
  static void showSuccess(BuildContext context, String message) {
    _show(context, message, isError: false);
  }

  static void showError(BuildContext context, String message) {
    _show(context, message, isError: true);
  }

  static void _show(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isError
        ? (isDark ? AppColors.errorDark : AppColors.errorLight)
        : (isDark ? AppColors.successDark : AppColors.successLight);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bg,
          content: Text(
            message,
            style: TextStyle(
              color: isDark ? AppColors.backgroundDark : Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }
}
