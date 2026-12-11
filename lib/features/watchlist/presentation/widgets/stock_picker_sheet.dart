import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../market/domain/instrument.dart';
import '../../../market/presentation/widgets/change_badge.dart';
import '../../../market/presentation/widgets/live_quote_builder.dart';
import '../../../market/presentation/widgets/stock_avatar.dart';
import '../../application/watchlist_controller.dart';

Future<void> showStockPickerSheet(BuildContext context, {required String watchlistId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.86),
    builder: (_) => StockPickerSheet(watchlistId: watchlistId),
  );
}

/// Shows all ten stocks with live prices; tapping toggles membership of the
/// watchlist immediately (and persists it).
class StockPickerSheet extends ConsumerWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(watchlistsProvider.select(
      (state) => state.lists.where((l) => l.id == watchlistId).firstOrNull,
    ));
    if (list == null) return const SizedBox.shrink();
    final controller = ref.read(watchlistsProvider.notifier);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add stocks', style: AppText.title(22)),
                      const SizedBox(height: 3),
                      Text(
                        '${list.symbols.length} of ${Instruments.all.length} in ${list.name}',
                        style: AppText.label(13),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: Instruments.all.length,
              itemBuilder: (context, index) {
                final instrument = Instruments.all[index];
                final added = list.contains(instrument.symbol);
                return InkWell(
                  key: ValueKey(instrument.symbol),
                  onTap: () => added
                      ? controller.removeSymbol(list.id, instrument.symbol)
                      : controller.addSymbol(list.id, instrument.symbol),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    child: Row(
                      children: [
                        StockAvatar(symbol: instrument.symbol, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(instrument.symbol, style: AppText.title(15, weight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(
                                instrument.name,
                                style: AppText.label(12, color: AppColors.inkFaint),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        LiveQuoteBuilder(
                          symbol: instrument.symbol,
                          builder: (context, quote, _) => Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(quote.ltp.format(), style: AppText.number(14.5, weight: FontWeight.w700)),
                              ChangeBadge(change: quote.change, percent: quote.changePercent, fontSize: 11.5),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: Icon(
                            added ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                            key: ValueKey(added),
                            color: added ? AppColors.violet : AppColors.inkFaint,
                            semanticLabel: added ? 'In watchlist' : 'Not in watchlist',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
