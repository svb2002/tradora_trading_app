import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_messenger.dart';
import '../core/widgets/app_background.dart';
import 'home_shell.dart';
import 'splash_screen.dart';

class TradingApp extends ConsumerWidget {
  const TradingApp({super.key, this.showSplash = true});

  /// Tests turn the intro animation off.
  final bool showSplash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Tradora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      scaffoldMessengerKey: ref.watch(appMessengerProvider).key,
      builder: (context, child) => AppFrame(child: child ?? const SizedBox.shrink()),
      home: showSplash ? const SplashGate(child: HomeShell()) : const HomeShell(),
    );
  }
}
