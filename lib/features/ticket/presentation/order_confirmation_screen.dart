import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_tab.dart';
import '../../../core/money/formatting.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/surface_card.dart';
import '../../portfolio/domain/order.dart';
import 'widgets/ticket_sections.dart';

/// Shown after a successful order. Everything on it is the *executed* record:
/// the fill price and value come from the order, not from the live feed.
class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.order, required this.balanceAfter});

  final Order order;
  final Money balanceAfter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBuy = order.side == OrderSide.buy;
    return AppBackground(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                  child: Column(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.elasticOut,
                        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: AppColors.gainTint,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.gain.withValues(alpha: 0.25), width: 8),
                          ),
                          child: const Icon(Icons.check_rounded, size: 48, color: AppColors.gain),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text('Order executed', style: AppText.title(26)),
                      const SizedBox(height: 6),
                      Text(
                        '${isBuy ? 'Bought' : 'Sold'} ${order.quantity} ${order.symbol} at ${order.price.format()}',
                        style: AppText.label(14.5),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      SurfaceCard(
                        child: Column(
                          children: [
                            _Row('Order ID', order.id),
                            _Row('Stock', order.symbol),
                            _Row(
                              'Side',
                              order.side.label.toUpperCase(),
                              color: sideColor(order.side),
                            ),
                            _Row('Quantity', '${order.quantity}'),
                            _Row('Executed price', order.price.format()),
                            const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider()),
                            _Row(isBuy ? 'Total debited' : 'Total credited', order.value.format(), strong: true),
                            _Row('Wallet balance', balanceAfter.format()),
                            _Row('Time', formatTimestamp(order.executedAt)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: () => _goTo(context, ref, AppTab.holdings),
                      child: const Text('View holdings'),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goTo(BuildContext context, WidgetRef ref, AppTab tab) {
    ref.read(selectedTabProvider.notifier).select(tab);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color, this.strong = false});

  final String label;
  final String value;
  final Color? color;
  final bool strong;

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
              style: AppText.number(strong ? 16 : 14, weight: strong ? FontWeight.w800 : FontWeight.w700, color: color ?? AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
