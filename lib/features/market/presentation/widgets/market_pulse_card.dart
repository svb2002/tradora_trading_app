import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/hero_card.dart';
import '../../../../core/widgets/live_dot.dart';
import '../../../portfolio/application/account_controller.dart';
import '../../application/market_providers.dart';
import '../../data/quote_board.dart';
import '../../domain/market_breadth.dart';

/// Violet hero card on the Market tab: average move, advancers vs decliners,
/// wallet balance and the live feed rate.
///
/// It aggregates all ten stocks, so it listens to `board.updates` (one signal
/// per frame) instead of ten separate notifiers.
class MarketPulseCard extends ConsumerWidget {
  const MarketPulseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(quoteBoardProvider);
    final balance = ref.watch(accountProvider.select((account) => account.cash));

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Market pulse', style: AppText.label(14, weight: FontWeight.w600, color: Colors.white70)),
              const Spacer(),
              const _LivePill(),
            ],
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: board.updates,
            builder: (context, _) {
              final breadth = MarketBreadth.from(board.symbols.map(board.latest));
              final change = breadth.averageChange;
              final color = change.isNegative
                  ? AppColors.lossOnDark
                  : change.isPositive
                      ? AppColors.gainOnDark
                      : Colors.white;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(change.format(), style: AppText.number(38, weight: FontWeight.w800, color: color)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'avg. move today',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label(13, color: Colors.white70),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _BreadthBar(breadth: breadth),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${breadth.advancing} advancing',
                        style: AppText.number(13, color: AppColors.gainOnDark),
                      ),
                      Text(
                        '${breadth.declining} declining',
                        style: AppText.number(13, color: AppColors.lossOnDark),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Stat(label: 'Available balance', value: balance.format())),
              ValueListenableBuilder<FeedStats>(
                valueListenable: board.stats,
                builder: (context, stats, _) => _Stat(
                  label: 'Feed',
                  value: '${stats.ticksPerSecond} ticks/s',
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveDot(),
          SizedBox(width: 8),
          Text(
            'LIVE',
            style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}

class _BreadthBar extends StatelessWidget {
  const _BreadthBar({required this.breadth});

  final MarketBreadth breadth;

  @override
  Widget build(BuildContext context) {
    final track = Colors.white.withValues(alpha: 0.2);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 8,
        child: breadth.total == 0
            ? Container(color: track)
            : Row(
                children: [
                  if (breadth.advancing > 0)
                    Expanded(flex: breadth.advancing, child: Container(color: AppColors.gainOnDark)),
                  if (breadth.unchanged > 0)
                    Expanded(flex: breadth.unchanged, child: Container(color: track)),
                  if (breadth.declining > 0)
                    Expanded(flex: breadth.declining, child: Container(color: AppColors.lossOnDark)),
                ],
              ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.alignEnd = false});

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label(12, color: Colors.white70)),
        const SizedBox(height: 3),
        Text(value, style: AppText.number(16, weight: FontWeight.w700, color: Colors.white)),
      ],
    );
  }
}
