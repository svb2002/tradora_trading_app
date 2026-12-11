import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_nav_bar.dart';
import '../../../app/app_tab.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../core/widgets/screen_header.dart';
import '../../portfolio/application/account_controller.dart';
import '../application/holdings_providers.dart';
import '../domain/holdings_view.dart';
import 'widgets/holdings_list.dart';
import 'widgets/holdings_summary_card.dart';

/// Portfolio view: aggregate summary on top, sortable live positions below.
class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holdings = ref.watch(accountProvider.select((account) => account.holdings));
    final sort = ref.watch(holdingSortProvider);
    final count = holdings.length;

    return ListView(
      padding: EdgeInsets.only(bottom: AppNavBar.reservedHeight(context)),
      children: [
        ScreenHeader(
          title: 'Holdings',
          subtitle: count == 0 ? 'Your portfolio' : '$count ${count == 1 ? 'position' : 'positions'} • live P&L',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: HoldingsSummaryCard(holdings: holdings.values),
        ),
        const SizedBox(height: 22),
        if (holdings.isEmpty)
          EmptyState(
            icon: Icons.pie_chart_outline_rounded,
            title: 'No holdings yet',
            message: 'Buy a stock from the market or a watchlist and it will show up here with live P&L.',
            action: FilledButton(
              onPressed: () => ref.read(selectedTabProvider.notifier).select(AppTab.market),
              style: FilledButton.styleFrom(minimumSize: const Size(220, 54)),
              child: const Text('Explore the market'),
            ),
          )
        else ...[
          _SortBar(sort: sort, onTap: ref.read(holdingSortProvider.notifier).tap),
          const SizedBox(height: 14),
          HoldingsList(holdings: holdings, sort: sort),
        ],
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.sort, required this.onTap});

  final HoldingSort sort;
  final ValueChanged<HoldingSortField> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text('Sort by', style: AppText.label(13, weight: FontWeight.w600)),
          const SizedBox(width: 12),
          for (final field in HoldingSortField.values) ...[
            PillChip(
              dense: true,
              label: field.label,
              selected: sort.field == field,
              icon: sort.field == field
                  ? (sort.ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                  : null,
              onTap: () => onTap(field),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
