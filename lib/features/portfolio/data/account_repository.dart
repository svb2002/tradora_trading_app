import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/storage/key_value_store.dart';
import '../domain/account.dart';

/// Persists the [Account] snapshot as a single versioned JSON document.
class AccountRepository {
  AccountRepository(this._store);

  static const storageKey = 'account.v1';

  final KeyValueStore _store;

  /// Restores the saved account, or a fresh one on first launch.
  ///
  /// A corrupt payload must never brick the app: it is set aside under
  /// `<key>.corrupt` for inspection and the user starts from a clean account.
  Account load() {
    final raw = _store.read(storageKey);
    if (raw == null) return Account.initial();
    try {
      return Account.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (error) {
      debugPrint('AccountRepository: discarding unreadable account ($error)');
      _store.write('$storageKey.corrupt', raw);
      return Account.initial();
    }
  }

  Future<void> save(Account account) => _store.write(storageKey, jsonEncode(account.toJson()));

  Future<void> clear() => _store.remove(storageKey);
}
