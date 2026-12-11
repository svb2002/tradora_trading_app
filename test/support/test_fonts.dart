import 'dart:io';

import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads the Roboto that ships with the Flutter SDK so widget tests lay text
/// out with realistic metrics. Flutter's default test font (Ahem) draws every
/// glyph as a full-width square, which makes dense numeric rows overflow in
/// tests even though they fit on a device.
///
/// Silently does nothing if the SDK fonts can't be found.
Future<void> loadTestFonts() async {
  if (_loaded) return;
  _loaded = true;
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;

  final loader = FontLoader('Roboto');
  for (final name in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
    final file = File('${dir.path}/Roboto-$name.ttf');
    if (file.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
  }
  await loader.load();
}
