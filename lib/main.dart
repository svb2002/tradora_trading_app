import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/storage/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open persistent storage before the first frame so saved watchlists, wallet
  // and holdings are on screen immediately (no loading flash).
  KeyValueStore store;
  try {
    store = SharedPrefsStore(await SharedPreferences.getInstance());
  } on Object catch (error) {
    // Storage unavailable: keep the app usable, it just won't remember anything.
    debugPrint('Persistent storage unavailable, running in memory only: $error');
    store = MemoryStore();
  }

  runApp(
    ProviderScope(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
      child: const TradingApp(),
    ),
  );
}
