import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/responsive_size.dart';

/// Rounded card with a crisp 1dp border for high daylight contrast on cheap LCDs.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.borderRadius,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.surfaceCard;
    final border = borderColor ?? AppColors.outline;
    final radius = borderRadius ?? BorderRadius.circular(AppRadius.md.adaptSize);
    final effectivePadding = padding ?? EdgeInsets.all(AppSpacing.lg.w);
    final effectiveMargin =
        margin ?? EdgeInsets.symmetric(vertical: AppSpacing.xs.h);

    Widget content = Padding(
      padding: effectivePadding,
      child: child,
    );

    if (onTap != null || onLongPress != null) {
      content = InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        child: content,
      );
    }

    return Container(
      margin: effectiveMargin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: border, width: borderWidth),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
