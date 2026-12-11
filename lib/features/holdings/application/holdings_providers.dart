import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/holdings_view.dart';

/// Active holdings sort. Kept in a provider so it survives tab switches.
final holdingSortProvider = NotifierProvider<HoldingSortController, HoldingSort>(HoldingSortController.new);

class HoldingSortController extends Notifier<HoldingSort> {
  @override
  HoldingSort build() => HoldingSort.initial;

  void tap(HoldingSortField field) => state = state.tap(field);
}
