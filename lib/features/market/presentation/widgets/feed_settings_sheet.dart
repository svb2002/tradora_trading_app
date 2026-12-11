import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/pill_chip.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../portfolio/application/account_controller.dart';
import '../../application/market_providers.dart';
import '../../data/feed_config.dart';
import '../../data/quote_board.dart';
import '../../domain/instrument.dart';

Future<void> showFeedSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const FeedSettingsSheet(),
  );
}

/// Debug controls: tick rate (incl. stress levels), live throughput stats and
/// a demo-account reset.
class FeedSettingsSheet extends ConsumerWidget {
  const FeedSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(tickRateProvider);
    final board = ref.watch(quoteBoardProvider);
    final count = Instruments.all.length;
    final total = rate * count;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Feed settings', style: AppText.title(22)),
            const SizedBox(height: 4),
            Text('Debug controls for the mock market feed.', style: AppText.label(13.5)),
            const SizedBox(height: 22),
            Text('Tick rate per stock', style: AppText.title(15)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in FeedConfig.presets)
                  PillChip(
                    dense: true,
                    label: '${preset.toStringAsFixed(0)}/s',
                    selected: rate == preset,
                    onTap: () => ref.read(tickRateProvider.notifier).setRate(preset),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${_trim(rate)} ticks/s per stock = ${_trim(total)} ticks/s across $count stocks'
              '${rate >= FeedConfig.stressThreshold ? ' • stress mode' : ''}',
              style: AppText.label(12.5, color: rate >= FeedConfig.stressThreshold ? AppColors.loss : AppColors.inkSoft),
            ),
            const SizedBox(height: 18),
            SurfaceCard(
              color: AppColors.canvasBottom,
              shadow: false,
              radius: 18,
              child: ValueListenableBuilder<FeedStats>(
                valueListenable: board.stats,
                builder: (context, stats, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _Metric(label: 'Ticks received', value: '${stats.ticksPerSecond}/s')),
                        Expanded(child: _Metric(label: 'UI refreshes', value: '${stats.updatesPerSecond}/s')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Ticks update prices instantly but repaint at most once per stock per frame, '
                      'so the UI stays smooth at any rate.',
                      style: AppText.label(12, color: AppColors.inkSoft).copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Divider(),
            const SizedBox(height: 14),
            Text('Demo account', style: AppText.title(15)),
            const SizedBox(height: 4),
            Text(
              'Restore the wallet to ₹10,00,000 and clear holdings and order history.',
              style: AppText.label(12.5),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _confirmReset(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.loss,
                side: const BorderSide(color: AppColors.loss),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset demo account', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset demo account?'),
        content: const Text('Your wallet, holdings and order history will be reset. Watchlists are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.loss),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ref.read(accountProvider.notifier).reset();
      Navigator.pop(context);
    }
  }

  static String _trim(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label(12)),
        const SizedBox(height: 2),
        Text(value, style: AppText.number(20, weight: FontWeight.w800)),
      ],
    );
  }
}
