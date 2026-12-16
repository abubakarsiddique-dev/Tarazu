import 'package:flutter/material.dart';

// These are the Viewport values of your Figma Design.
// These are used in the code as a reference to create your UI Responsively.
const num figmaDesignWidth = 360;
const num figmaDesignHeight = 800;
const num figmaDesignStatusBar = 0;
const double _tabletBreakpoint = 600;
const double _maxPhoneScaleWidth = 450;
const double _maxPhoneScaleHeight = 960;

typedef ResponsiveBuild = Widget Function(
  BuildContext context,
  Orientation orientation,
  DeviceType deviceType,
);

extension ResponsiveExtension on num {
  /// Effective viewport width used for scaling (capped on tablets/desktops so
  /// typography and controls stay well-proportioned on large screens).
  double get _width =>
      SizeUtils.width > _maxPhoneScaleWidth ? _maxPhoneScaleWidth : SizeUtils.width;

  /// Effective viewport height used for scaling.
  double get _height => SizeUtils.height > _maxPhoneScaleHeight
      ? _maxPhoneScaleHeight
      : SizeUtils.height;

  /// This method is used to set padding/margin (for the left and Right side) &
  /// width of the screen or widget according to the Viewport width.
  double get w => ((this * _width) / figmaDesignWidth);

  /// This method is used to set padding/margin (for the top and bottom side) &
  /// height of the screen or widget according to the Viewport height.
  double get h => (this * _height) / (figmaDesignHeight - figmaDesignStatusBar);

  /// This method is used to set smallest px in image height and width
  double get adaptSize {
    var height = h;
    var width = w;
    return height < width ? height.toDoubleValue() : width.toDoubleValue();
  }

  /// This method is used to set text font size according to Viewport
  double get fSize => adaptSize;

  /// Semantic alias for responsive typography. Keep [fSize] for compatibility.
  double get sp => adaptSize;
}

extension FormatExtension on double {
  /// Return a [double] value with formatted according to provided fractionDigits
  double toDoubleValue({int fractionDigits = 2}) {
    return double.parse(toStringAsFixed(fractionDigits));
  }

  double isNonZero({num defaultValue = 0.0}) {
    return this > 0 ? this : defaultValue.toDouble();
  }
}

class Sizer extends StatelessWidget {
  const Sizer({super.key, required this.builder});

  /// Builds the widget whenever the orientation changes.
  final ResponsiveBuild builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return OrientationBuilder(
          builder: (context, orientation) {
            SizeUtils.setScreenSize(constraints, orientation);
            return builder(context, orientation, SizeUtils.deviceType);
          },
        );
      },
    );
  }
}

class SizeUtils {
  /// Device's BoxConstraints
  static BoxConstraints boxConstraints = const BoxConstraints();

  /// Device's Orientation
  static Orientation orientation = Orientation.portrait;

  /// Type of Device (mobile, tablet, or desktop).
  static DeviceType deviceType = DeviceType.mobile;

  /// Device's Height
  static double height = figmaDesignHeight.toDouble();

  /// Device's Width
  static double width = figmaDesignWidth.toDouble();

  static void setScreenSize(
    BoxConstraints constraints,
    Orientation currentOrientation,
  ) {
    boxConstraints = constraints;
    orientation = currentOrientation;

    if (orientation == Orientation.portrait) {
      width = boxConstraints.maxWidth.isNonZero(
        defaultValue: figmaDesignWidth,
      );
      height = boxConstraints.maxHeight.isNonZero(
        defaultValue: figmaDesignHeight,
      );
    } else {
      width = boxConstraints.maxHeight.isNonZero(
        defaultValue: figmaDesignWidth,
      );
      height = boxConstraints.maxWidth.isNonZero(
        defaultValue: figmaDesignHeight,
      );
    }
    deviceType = width >= _tabletBreakpoint
        ? (width >= 900 ? DeviceType.desktop : DeviceType.tablet)
        : DeviceType.mobile;
  }
}

enum DeviceType { mobile, tablet, desktop }
