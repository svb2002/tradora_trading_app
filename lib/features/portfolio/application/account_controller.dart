import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/app_messenger.dart';
import '../../market/application/market_providers.dart';
import '../data/account_repository.dart';
import '../domain/account.dart';
import '../domain/order_engine.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(keyValueStoreProvider)),
);

/// Source of "now" for order timestamps (overridable in tests).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final accountProvider = NotifierProvider<AccountController, Account>(AccountController.new);

class AccountController extends Notifier<Account> {
  AccountRepository get _repository => ref.read(accountRepositoryProvider);

  @override
  Account build() => _repository.load();

  /// Places a market order.
  ///
  /// The price is read from the board **inside this call** — the LTP at the
  /// instant of submission, not whatever the screen last painted — and the
  /// whole read → validate → apply sequence is synchronous, so no tick or second
  /// tap can interleave. Persistence happens afterwards, off the hot path.
  OrderOutcome placeOrder(OrderRequest request) {
    final price = ref.read(quoteBoardProvider).latest(request.symbol).ltp;
    final outcome = OrderEngine.execute(
      state,
      request,
      price: price,
      now: ref.read(clockProvider)(),
    );
    if (outcome case OrderFilled(:final account)) {
      state = account;
      _persist();
    }
    return outcome;
  }

  /// Resets wallet, holdings and order history to a fresh demo account.
  void reset() {
    state = Account.initial();
    _persist();
  }

  void _persist() {
    _repository.save(state).catchError((Object error) {
      debugPrint('Failed to persist account: $error');
      ref.read(appMessengerProvider).show('Couldn’t save your account. Changes may be lost on restart.');
    });
  }
}
