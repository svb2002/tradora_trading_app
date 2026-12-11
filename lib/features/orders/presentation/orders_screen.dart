import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_nav_bar.dart';
import '../../../core/money/formatting.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_card.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/surface_card.dart';
import '../../portfolio/application/account_controller.dart';
import '../../portfolio/domain/order.dart';
import '../../ticket/presentation/widgets/ticket_sections.dart' show sideColor;

/// Wallet balance and the persisted order history (newest first).
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(accountProvider.select((account) => account.orders));
    final cash = ref.watch(accountProvider.select((account) => account.cash));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: 'Orders',
            subtitle: orders.isEmpty ? 'Your order history' : '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Wallet balance', style: AppText.label(14, weight: FontWeight.w600, color: Colors.white70)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      cash.format(),
                      key: const ValueKey('wallet-balance'),
                      style: AppText.number(34, weight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 22)),
        if (orders.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No orders yet',
              message: 'Orders you place show up here, and are kept across restarts.',
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, AppNavBar.reservedHeight(context)),
            sliver: SliverList.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _OrderTile(order: orders[index]),
            ),
          ),
      ],
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final color = sideColor(order.side);
    final isBuy = order.side == OrderSide.buy;
    return SurfaceCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isBuy ? AppColors.gainTint : AppColors.lossTint,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              isBuy ? 'BUY' : 'SELL',
              style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w900, letterSpacing: 0.4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.symbol, style: AppText.title(15.5, weight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(
                  '${order.quantity} × ${order.price.format()}',
                  style: AppText.number(12.5, weight: FontWeight.w500, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isBuy ? '-' : '+'}${order.value.format()}',
                // Neutral ink: the badge already carries buy/sell colour, and a
                // green "-" / red "+" would read backwards for cash flow.
                style: AppText.number(15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                '${formatDay(order.executedAt)}, ${formatClock(order.executedAt)}',
                style: AppText.label(11.5, color: AppColors.inkFaint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
