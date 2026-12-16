import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/responsive_size.dart';
import 'primary_button.dart';

/// Consistent empty state with icon badge, clear message, and optional CTA button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.compact = false,
  });

  final String? title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;

  /// Use compact = true when embedding inside a scrollable section rather than full screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(
          (compact ? AppSpacing.xl : AppSpacing.xxl).adaptSize,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: (compact ? 56 : 72).adaptSize,
              height: (compact ? 56 : 72).adaptSize,
              decoration: const BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: (compact ? 28 : 36).adaptSize,
                color: AppColors.secondary,
              ),
            ),
            SizedBox(height: (compact ? AppSpacing.md : AppSpacing.lg).h),
            if (title != null && title!.isNotEmpty) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              SizedBox(height: AppSpacing.xs.h),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppSpacing.lg.h),
              PrimaryButton(
                label: actionLabel!,
                icon: actionIcon,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
