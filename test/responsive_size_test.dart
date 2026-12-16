import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarazu/core/theme/app_theme.dart';
import 'package:tarazu/core/utils/responsive_size.dart';

void main() {
  tearDown(() {
    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 360, maxHeight: 800),
      Orientation.portrait,
    );
  });

  test('matches reference 360x800 baseline 1:1', () {
    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 360, maxHeight: 800),
      Orientation.portrait,
    );
    expect(SizeUtils.deviceType, DeviceType.mobile);
    expect(16.w, 16.0);
    expect(20.h, 20.0);
    expect(14.sp, 14.0);
    expect(14.fSize, 14.0);
    expect(32.adaptSize, 32.0);
  });

  test('scales down on compact 320x568 devices and up on 412x915 phones', () {
    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 320, maxHeight: 568),
      Orientation.portrait,
    );
    expect(SizeUtils.deviceType, DeviceType.mobile);
    expect(36.w, closeTo(32.0, 0.01));
    expect(16.sp < 16.0, isTrue);

    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 412, maxHeight: 915),
      Orientation.portrait,
    );
    expect(SizeUtils.deviceType, DeviceType.mobile);
    expect(16.w > 16.0, isTrue);
    expect(16.sp > 16.0, isTrue);
  });

  test('detects tablet/desktop and caps extreme font/button scaling', () {
    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 768, maxHeight: 1024),
      Orientation.portrait,
    );
    expect(SizeUtils.deviceType, DeviceType.tablet);
    // Capped at min(960/800, 450/360) = 1.2x instead of 2.13x so UI stays proportional.
    expect(16.sp, 19.2);

    SizeUtils.setScreenSize(
      const BoxConstraints(maxWidth: 1200, maxHeight: 800),
      Orientation.landscape,
    );
    expect(SizeUtils.deviceType, DeviceType.tablet);
  });

  testWidgets('Sizer updates AppTheme and renders without overflow across screen sizes', (
    tester,
  ) async {
    for (final size in const [
      Size(320, 568),
      Size(360, 800),
      Size(412, 915),
      Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        Sizer(
          builder: (context, orientation, deviceType) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: Text(
                  'Tarazu',
                  style: AppTextStyles.displayNumber,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    }
    tester.view.reset();
  });
}
