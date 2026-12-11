import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Minimal synchronous-read / async-write persistence used by the repositories.
///
/// Reads are synchronous because the backing store is fully loaded before
/// `runApp`, so providers can build their initial state without a loading
/// screen and restored data is on screen from the very first frame.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SharedPrefsStore implements KeyValueStore {
  SharedPrefsStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    final saved = await _prefs.setString(key, value);
    if (!saved) throw StateError('Could not persist "$key"');
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}

/// Non-persistent store: used by tests and as a fallback if the platform
/// storage cannot be opened (the app keeps working, it just forgets on exit).
class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? initial]) : data = {...?initial};

  final Map<String, String> data;

  @override
  String? read(String key) => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);
}

/// Overridden in `main()` once the platform store has been opened.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError('keyValueStoreProvider must be overridden'),
);
