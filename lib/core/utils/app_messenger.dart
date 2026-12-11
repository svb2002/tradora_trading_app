import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lets non-UI code (controllers) surface a message without a `BuildContext`.
class AppMessenger {
  final GlobalKey<ScaffoldMessengerState> key = GlobalKey<ScaffoldMessengerState>();

  /// Keeps snackbars clear of the floating bottom navigation bar.
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 0, 16, 96);

  void show(String message, {String? actionLabel, VoidCallback? onAction}) {
    final messenger = key.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          margin: _margin,
          action: actionLabel == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
        ),
      );
  }
}

final appMessengerProvider = Provider<AppMessenger>((ref) => AppMessenger());
