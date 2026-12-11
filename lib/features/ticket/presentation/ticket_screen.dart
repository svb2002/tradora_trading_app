import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../market/application/market_providers.dart';
import '../../portfolio/application/account_controller.dart';
import '../../portfolio/domain/order.dart';
import '../../portfolio/domain/order_engine.dart';
import '../../portfolio/domain/quantity_parser.dart';
import '../domain/ticket_draft.dart';
import 'order_confirmation_screen.dart';
import 'widgets/ticket_sections.dart';

/// Simulated market-order form for one stock.
///
/// The body re-evaluates a [TicketDraft] whenever the live LTP, the typed
/// quantity, the side or the account changes — so the price, projected order
/// value, inline error and submit state always describe the same instant.
/// The order itself is filled by `AccountController.placeOrder`, which re-reads
/// the LTP at the moment of submission.
class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
    this.initialQuantity = 1,
  });

  final String symbol;
  final OrderSide initialSide;
  final int initialQuantity;

  /// Opens the ticket pre-filled for [symbol].
  static Future<void> open(
    BuildContext context, {
    required String symbol,
    OrderSide side = OrderSide.buy,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => TicketScreen(symbol: symbol, initialSide: side),
      ),
    );
  }

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> {
  late final TextEditingController _quantity = TextEditingController(text: '${widget.initialQuantity}');
  late final ValueNotifier<OrderSide> _side = ValueNotifier(widget.initialSide);

  /// Guards against a double-tap placing the order twice.
  bool _submitted = false;

  @override
  void dispose() {
    _quantity.dispose();
    _side.dispose();
    super.dispose();
  }

  void _setQuantity(int value) {
    final text = '$value';
    _quantity.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _step(int delta) {
    final current = QuantityParse.parse(_quantity.text).quantity ?? 0;
    final next = (current + delta).clamp(1, QuantityParse.maxPerOrder);
    _setQuantity(next);
  }

  void _submit(TicketDraft draft) {
    if (_submitted || !draft.canSubmit) return;
    setState(() => _submitted = true);

    final outcome = ref.read(accountProvider.notifier).placeOrder(
          OrderRequest(symbol: widget.symbol, side: draft.side, quantity: draft.quantity!),
        );

    switch (outcome) {
      case OrderFilled(:final order, :final account):
        HapticFeedback.mediumImpact();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => OrderConfirmationScreen(order: order, balanceAfter: account.cash),
          ),
        );
      case OrderRejected(:final issue):
        // The price moved between the last frame and the tap and the order no
        // longer fits. Nothing was executed; the form already shows why.
        setState(() => _submitted = false);
        ref.read(appMessengerProvider).show(issue.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    final quote = ref.watch(quoteBoardProvider).quote(widget.symbol);

    return AppBackground(
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([quote, _quantity, _side]),
            builder: (context, _) {
              final draft = TicketDraft.evaluate(
                account: account,
                symbol: widget.symbol,
                side: _side.value,
                quantityText: _quantity.text,
                ltp: quote.value.ltp,
              );
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 14),
                        Text('Place order', style: AppText.title(22)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        children: [
                          TicketStockCard(symbol: widget.symbol, quote: quote.value),
                          const SizedBox(height: 14),
                          SideToggle(side: draft.side, onChanged: (side) => _side.value = side),
                          const SizedBox(height: 14),
                          QuantityCard(
                            controller: _quantity,
                            draft: draft,
                            onStep: _step,
                            onSet: _setQuantity,
                          ),
                          const SizedBox(height: 14),
                          OrderSummaryCard(draft: draft),
                        ],
                      ),
                    ),
                  ),
                  SubmitBar(draft: draft, busy: _submitted, onSubmit: () => _submit(draft)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
