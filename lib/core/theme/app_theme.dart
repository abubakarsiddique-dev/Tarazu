import 'package:flutter/material.dart';

import '../utils/responsive_size.dart';

/// Spacing scale (4 / 8 / 12 / 16 / 24 / 32) and minimum tap targets.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Bottom list padding so a FloatingActionButton never covers the last item.
  static const double fabClearance = 96;

  /// Minimum interactive tap target size (Material 3 accessibility guideline).
  static const double minTapTarget = 48;
  static const double primaryButtonHeight = 52;
}

/// Consistent border radii across cards, inputs, buttons, and sheets.
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double sheet = 20;

  static const BorderRadius brSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius brMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius brLg = BorderRadius.all(Radius.circular(lg));
}

/// High-contrast semantic colors designed for outdoor daylight readability
/// on budget Android LCD screens.
class AppColors {
  AppColors._();

  // Brand / Primary (deep trustworthy ledger & recycling green)
  static const Color primary = Color(0xFF1B6B2F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDCF2E1);
  static const Color onPrimaryContainer = Color(0xFF093815);

  // Secondary (muted slate-green for supporting stats & tonal buttons)
  static const Color secondary = Color(0xFF3F5243);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE4ECE5);
  static const Color onSecondaryContainer = Color(0xFF142418);

  // Warm neutral ledger background & crisp white cards
  static const Color background = Color(0xFFF7F6F2);
  static const Color surface = Color(0xFFF7F6F2);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFECEAE3);

  // Borders & Dividers
  static const Color outline = Color(0xFFC8C5BC);
  static const Color outlineVariant = Color(0xFFDFDDD5);

  // High-contrast text
  static const Color textPrimary = Color(0xFF171A17);
  static const Color textSecondary = Color(0xFF525853);

  // Munshi / Warning highlight (warm amber-orange)
  static const Color munshiAccent = Color(0xFFD95D00);
  static const Color munshiContainer = Color(0xFFFFF4E8);
  static const Color onMunshiContainer = Color(0xFF4D1F00);

  // Status: Success & Error
  static const Color success = Color(0xFF1B6B2F);
  static const Color successContainer = Color(0xFFDCF2E1);
  static const Color error = Color(0xFFC62828);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFDECEA);
  static const Color onErrorContainer = Color(0xFF410002);
}

/// Specialized text styles for currency (`Rs`) and weights (`kg`, `paka seer`)
/// with tabular figures so columns and live totals never jitter.
class AppTextStyles {
  AppTextStyles._();

  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  /// Hero totals: Today's total, Slip total, Net profit (30sp ExtraBold).
  static TextStyle get displayNumber => TextStyle(
        fontSize: 30.sp,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -0.5,
        color: AppColors.textPrimary,
        fontFeatures: _tabular,
      );

  /// Secondary stat cards, dialog totals, slip line totals (22sp Bold).
  static TextStyle get statNumber => TextStyle(
        fontSize: 22.sp,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.25,
        color: AppColors.textPrimary,
        fontFeatures: _tabular,
      );

  /// Trailing Rs / kg amounts in list rows (17sp Bold).
  static TextStyle get cardAmount => TextStyle(
        fontSize: 17.sp,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppColors.textPrimary,
        fontFeatures: _tabular,
      );

  /// Section headers ("Today's purchases", "Select material").
  static TextStyle get sectionHeader => TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.textPrimary,
      );

  /// Badges, sync pills, Munshi tag (12sp SemiBold).
  static TextStyle get badge => TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: AppColors.textSecondary,
      );
}

class AppTheme {
  AppTheme._();

  /// Kept so any existing code referencing `AppTheme.primary` continues to work.
  static const Color primary = AppColors.primary;

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      tertiary: AppColors.munshiAccent,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.munshiContainer,
      onTertiaryContainer: AppColors.onMunshiContainer,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceVariant,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    );

    final textTheme = TextTheme(
      headlineLarge: AppTextStyles.displayNumber,
      headlineMedium: TextStyle(
        fontSize: 26.sp,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: AppColors.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: AppTextStyles.statNumber,
      titleLarge: TextStyle(
        fontSize: 20.sp,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: AppColors.textSecondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: AppColors.textSecondary,
      ),
      labelLarge: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: AppColors.textPrimary,
      ),
      labelMedium: AppTextStyles.badge,
      labelSmall: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: AppColors.textSecondary,
      ),
    );

    final brSm = BorderRadius.circular(AppRadius.sm.adaptSize);
    final brMd = BorderRadius.circular(AppRadius.md.adaptSize);
    final brLg = BorderRadius.circular(AppRadius.lg.adaptSize);
    final tapTarget = AppSpacing.minTapTarget.h;
    final btnHeight = AppSpacing.primaryButtonHeight.h;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceCard,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary, size: 24.adaptSize),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.symmetric(vertical: AppSpacing.xs.h),
        shape: RoundedRectangleBorder(
          borderRadius: brMd,
          side: const BorderSide(color: AppColors.outline, width: 1),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg.w,
          vertical: AppSpacing.xs.h,
        ),
        minVerticalPadding: AppSpacing.sm.h,
        iconColor: AppColors.secondary,
        titleTextStyle: TextStyle(
          fontSize: 16.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCard,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg.w,
          vertical: AppSpacing.lg.h,
        ),
        labelStyle: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
        helperStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
        errorStyle: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.error,
        ),
        border: OutlineInputBorder(
          borderRadius: brMd,
          borderSide: const BorderSide(color: AppColors.outline, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: brMd,
          borderSide: const BorderSide(color: AppColors.outline, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: brMd,
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: brMd,
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: brMd,
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size.fromHeight(btnHeight),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg.w,
            vertical: AppSpacing.md.h,
          ),
          shape: RoundedRectangleBorder(borderRadius: brMd),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: Size.fromHeight(tapTarget),
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surfaceCard,
          side: const BorderSide(color: AppColors.outline, width: 1.2),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg.w,
            vertical: AppSpacing.md.h,
          ),
          shape: RoundedRectangleBorder(borderRadius: brMd),
          textStyle: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: Size(tapTarget, tapTarget),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md.w,
            vertical: AppSpacing.sm.h,
          ),
          shape: RoundedRectangleBorder(borderRadius: brSm),
          textStyle: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: Size(tapTarget, tapTarget),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: brLg),
        extendedTextStyle: TextStyle(
          fontSize: 16.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceCard,
        selectedColor: AppColors.primaryContainer,
        disabledColor: AppColors.surfaceVariant,
        secondarySelectedColor: AppColors.primaryContainer,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md.w,
          vertical: AppSpacing.sm.h,
        ),
        labelStyle: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.onPrimaryContainer,
        ),
        checkmarkColor: AppColors.onPrimaryContainer,
        side: const BorderSide(color: AppColors.outline, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: brMd),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(tapTarget, tapTarget)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: brMd),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.outline, width: 1.2),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primaryContainer;
            }
            return AppColors.surfaceCard;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.onPrimaryContainer;
            }
            return AppColors.textPrimary;
          }),
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.outlineVariant,
        thickness: 1,
        space: AppSpacing.lg.h,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: brLg),
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet.adaptSize),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: brMd),
      ),
    );
  }
}
