import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/pill_chip.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../market/domain/instrument.dart';
import '../../../market/domain/quote.dart';
import '../../../market/presentation/widgets/change_badge.dart';
import '../../../market/presentation/widgets/price_flash.dart';
import '../../../market/presentation/widgets/stock_avatar.dart';
import '../../../portfolio/domain/order.dart';
import '../../domain/ticket_draft.dart';

Color sideColor(OrderSide side) => side == OrderSide.buy ? AppColors.gain : AppColors.loss;

/// Stock identity + the **live** LTP (with flash), change, and day stats.
class TicketStockCard extends StatelessWidget {
  const TicketStockCard({super.key, required this.symbol, required this.quote});

  final String symbol;
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final instrument = Instruments.of(symbol);
    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              StockAvatar(symbol: symbol, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(symbol, style: AppText.title(20, weight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      instrument.name,
                      style: AppText.label(12.5, color: AppColors.inkFaint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PriceFlash(
                    price: quote.ltp,
                    radius: 12,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text(
                        quote.ltp.format(),
                        key: const ValueKey('ticket-ltp'),
                        style: AppText.number(24, weight: FontWeight.w800),
                      ),
                    ),
                  ),
                  ChangeBadge(change: quote.change, percent: quote.changePercent),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniStat(label: 'Prev close', value: quote.previousClose.format()),
              _MiniStat(label: 'Day low', value: quote.dayLow.format(), center: true),
              _MiniStat(label: 'Day high', value: quote.dayHigh.format(), end: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.center = false, this.end = false});

  final String label;
  final String value;
  final bool center;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label(11.5, color: AppColors.inkFaint)),
        const SizedBox(height: 3),
        Text(value, style: AppText.number(13, weight: FontWeight.w700)),
      ],
    );
  }
}

/// Buy / Sell segmented control.
class SideToggle extends StatelessWidget {
  const SideToggle({super.key, required this.side, required this.onChanged});

  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          for (final option in OrderSide.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: side == option,
                label: option.label,
                child: ExcludeSemantics(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(option),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: side == option ? sideColor(option) : Colors.transparent,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Text(
                        option.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: side == option ? Colors.white : AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Quantity input with steppers, quick amounts and the inline validation error.
class QuantityCard extends StatelessWidget {
  const QuantityCard({
    super.key,
    required this.controller,
    required this.draft,
    required this.onStep,
    required this.onSet,
  });

  final TextEditingController controller;
  final TicketDraft draft;
  final ValueChanged<int> onStep;
  final ValueChanged<int> onSet;

  static const List<int> _quick = [1, 5, 10, 25, 100];

  @override
  Widget build(BuildContext context) {
    final error = draft.isBlank ? null : draft.errorMessage;
    final hasError = error != null;
    final max = draft.maxQuantity;
    final shortcuts = [for (final q in _quick) if (q <= max) q];

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quantity', style: AppText.title(15)),
          const SizedBox(height: 12),
          Row(
            children: [
              _StepButton(icon: Icons.remove_rounded, tooltip: 'Decrease quantity', onTap: () => onStep(-1)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const ValueKey('quantity-field'),
                  controller: controller,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.done,
                  // Deliberately permissive: fractions and negatives can be *typed*
                  // so validation (not the keyboard) explains why they're rejected.
                  keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
                    LengthLimitingTextInputFormatter(9),
                  ],
                  style: AppText.number(28, weight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: '0',
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    enabledBorder: border(hasError ? AppColors.loss : AppColors.hairline),
                    focusedBorder: border(hasError ? AppColors.loss : AppColors.violet, 1.6),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _StepButton(icon: Icons.add_rounded, tooltip: 'Increase quantity', onTap: () => onStep(1)),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(Icons.error_outline_rounded, size: 17, color: AppColors.loss),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            error,
                            key: const ValueKey('quantity-error'),
                            style: AppText.label(12.5, weight: FontWeight.w600, color: AppColors.loss),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (max > 0) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final q in shortcuts) PillChip(dense: true, label: '$q', onTap: () => onSet(q)),
                PillChip(dense: true, label: 'Max $max', onTap: () => onSet(max)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            draft.side == OrderSide.buy
                ? (max > 0
                    ? 'You can afford up to $max ${max == 1 ? 'share' : 'shares'} at this price'
                    : 'Your balance can’t cover a single share right now')
                : (max > 0
                    ? 'You hold $max ${max == 1 ? 'share' : 'shares'} of ${draft.symbol}'
                    : 'You don’t hold any ${draft.symbol} shares'),
            style: AppText.label(12, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.violetTint,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox.square(dimension: 56, child: Icon(icon, color: AppColors.violet)),
        ),
      ),
    );
  }
}

/// Projected order value and wallet effect, live as the LTP moves.
class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({super.key, required this.draft});

  final TicketDraft draft;

  @override
  Widget build(BuildContext context) {
    final isBuy = draft.side == OrderSide.buy;
    final value = draft.orderValue;
    final after = draft.balanceAfter;
    final holding = draft.holding;
    final qty = draft.quantity;

    return SurfaceCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isBuy ? 'Order value' : 'Estimated proceeds', style: AppText.label(13)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value?.format() ?? '—',
                        key: const ValueKey('order-value'),
                        style: AppText.number(28, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              if (qty != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: Text('$qty × ${draft.ltp.format()}', style: AppText.number(12.5, color: AppColors.inkSoft)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 4),
          if (isBuy) ...[
            _InfoRow('Available balance', draft.account.cash.format()),
            _InfoRow(
              'Balance after order',
              after?.format() ?? '—',
              valueColor: after != null && after.isNegative ? AppColors.loss : null,
            ),
            if (holding != null)
              _InfoRow('Currently held', '${holding.quantity} @ ${holding.averageCost.format()}'),
          ] else ...[
            _InfoRow('Shares held', '${draft.heldQuantity}'),
            if (holding != null) _InfoRow('Average cost', holding.averageCost.format()),
            _InfoRow('Shares after sale', qty == null ? '—' : '${draft.heldQuantity - qty}'),
            _InfoRow('Balance after order', after?.format() ?? '—'),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.label(13.5)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: AppText.number(14, weight: FontWeight.w700, color: valueColor ?? AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom call-to-action; enabled only when the draft is valid.
class SubmitBar extends StatelessWidget {
  const SubmitBar({super.key, required this.draft, required this.onSubmit, required this.busy});

  final TicketDraft draft;
  final VoidCallback onSubmit;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = draft.canSubmit && !busy;
    final label = draft.canSubmit
        ? '${draft.side.label} ${draft.quantity} ${draft.symbol} • ${draft.orderValue!.format()}'
        : draft.isBlank
            ? 'Enter a quantity'
            : 'Can’t place this ${draft.side.label.toLowerCase()} order';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            key: const ValueKey('submit-order'),
            onPressed: enabled ? onSubmit : null,
            style: FilledButton.styleFrom(
              backgroundColor: sideColor(draft.side),
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.hairline,
              disabledForegroundColor: AppColors.inkFaint,
              minimumSize: const Size.fromHeight(58),
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          ),
          const SizedBox(height: 8),
          Text(
            'Market order • executes at the live price when you tap',
            style: AppText.label(11.5, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}
