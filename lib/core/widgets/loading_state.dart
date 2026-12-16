import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/responsive_size.dart';

/// Lightweight centered loading indicator for full screens or inline sections.
class LoadingState extends StatelessWidget {
  const LoadingState({
    super.key,
    this.message,
    this.compact = false,
  });

  final String? message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(
          (compact ? AppSpacing.xl : AppSpacing.xxl).adaptSize,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32.adaptSize,
              height: 32.adaptSize,
              child: const CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            if (message != null && message!.isNotEmpty) ...[
              SizedBox(height: AppSpacing.md.h),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
