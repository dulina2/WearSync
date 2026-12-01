import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Geometric Material 3 brand emblem for WearSync.
class WearSyncLogo extends StatelessWidget {
  const WearSyncLogo({
    super.key,
    this.size = 64,
    this.showWordmark = false,
  });

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(size * 0.28),
            border: Border.all(
              color: primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.watch_outlined,
                size: size * 0.52,
                color: primary,
              ),
              Positioned(
                right: size * 0.18,
                top: size * 0.18,
                child: Container(
                  width: size * 0.18,
                  height: size * 0.18,
                  decoration: BoxDecoration(
                    color: secondary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'WearSync',
            style: theme.textTheme.headlineMedium,
          ),
        ],
      ],
    );
  }
}
