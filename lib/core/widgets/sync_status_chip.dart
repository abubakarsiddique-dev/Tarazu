import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_size.dart';

/// Shows whether a single entry (or a list of entries) is synced or waiting for
/// internet. Can render as a compact icon for list rows or a labeled pill badge.
class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({
    super.key,
    required this.pendingSync,
    this.pendingCount,
    this.syncedLabel,
    this.pendingLabel,
    this.compact = false,
  });

  final bool pendingSync;
  final int? pendingCount;
  final String? syncedLabel;
  final String? pendingLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tooltipText =
        pendingSync ? AppStrings.waitingToSync : AppStrings.synced;

    if (compact) {
      return Tooltip(
        message: tooltipText,
        child: Container(
          padding: EdgeInsets.all(AppSpacing.xs.adaptSize),
          decoration: BoxDecoration(
            color: pendingSync ? AppColors.munshiContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm.adaptSize),
          ),
          child: Icon(
            pendingSync
                ? Icons.cloud_upload_outlined
                : Icons.cloud_done_outlined,
            size: 18.adaptSize,
            color: pendingSync ? AppColors.munshiAccent : AppColors.success,
          ),
        ),
      );
    }

    final label = pendingSync
        ? (pendingLabel ??
            (pendingCount != null && pendingCount! > 0
                ? '$pendingCount ${AppStrings.syncRemainingSuffix}'
                : AppStrings.waitingToSync))
        : (syncedLabel ?? AppStrings.synced);

    final bg =
        pendingSync ? AppColors.munshiContainer : AppColors.primaryContainer;
    final fg = pendingSync
        ? AppColors.onMunshiContainer
        : AppColors.onPrimaryContainer;
    final iconColor = pendingSync ? AppColors.munshiAccent : AppColors.primary;
    final border = pendingSync
        ? AppColors.munshiAccent.withValues(alpha: 0.45)
        : AppColors.primary.withValues(alpha: 0.3);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (AppSpacing.sm + 2).w,
        vertical: (AppSpacing.xs + 1).h,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm.adaptSize),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            pendingSync
                ? Icons.cloud_upload_outlined
                : Icons.cloud_done_outlined,
            size: 16.adaptSize,
            color: iconColor,
          ),
          SizedBox(width: (AppSpacing.xs + 2).w),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.badge.copyWith(color: fg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
