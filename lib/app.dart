import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/sync/write_failures.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/responsive_size.dart';

/// Lets us show a snackbar from anywhere (e.g. after a screen was popped).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

class KabariApp extends ConsumerWidget {
  const KabariApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A write that the server rejected after the UI already showed it as saved.
    ref.listen<WriteFailure?>(writeFailureProvider, (_, failure) {
      if (failure == null) return;
      rootMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(failure.message),
            duration: const Duration(seconds: 10),
            showCloseIcon: true,
          ),
        );
    });

    final router = ref.watch(routerProvider);

    return Sizer(
      builder: (context, orientation, deviceType) {
        return MaterialApp.router(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light,
          routerConfig: router,
          builder: (context, child) {
            if (child == null) return const SizedBox.shrink();
            // On tablets & desktops, center the app within a clean max width so
            // rows and forms never stretch across wide screens.
            if (deviceType != DeviceType.mobile) {
              return ColoredBox(
                color: AppColors.surfaceVariant,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: child,
                  ),
                ),
              );
            }
            return child;
          },
        );
      },
    );
  }
}
