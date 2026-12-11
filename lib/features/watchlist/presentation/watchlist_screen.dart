import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_nav_bar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/surface_card.dart';
import '../../market/presentation/widgets/quote_row.dart';
import '../../ticket/presentation/ticket_screen.dart';
import '../application/watchlist_controller.dart';
import '../domain/watchlist.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_name_dialog.dart';
import 'widgets/watchlist_tabs.dart';

enum _ListAction { rename, delete }

/// Multiple named watchlists with live prices.
///
/// Structure (which lists, which stocks, in what order) comes from
/// [watchlistsProvider]; prices never do. Each row binds to the quote board by
/// *symbol* under a `ValueKey(symbol)`, so after a drag-reorder every row still
/// shows its own stock's ticks, and a removed row's listener disappears with it.
class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(watchlistsProvider);
    final selected = state.selected;
    final bottomPadding = AppNavBar.reservedHeight(context);

    if (selected == null) {
      return ListView(
        padding: EdgeInsets.only(bottom: bottomPadding),
        children: [
          _header(context, state, null),
          EmptyState(
            icon: Icons.bookmark_add_rounded,
            title: 'No watchlists yet',
            message: 'Create a watchlist to keep the stocks you care about one tap away.',
            action: FilledButton.icon(
              onPressed: () => showWatchlistNameDialog(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create watchlist'),
              style: _yellowButton(minWidth: 220),
            ),
          ),
        ],
      );
    }

    return ReorderableListView.builder(
      padding: EdgeInsets.only(bottom: bottomPadding),
      buildDefaultDragHandles: false,
      header: _header(context, state, selected),
      footer: selected.symbols.isEmpty ? _emptyWatchlist(context, selected) : null,
      itemCount: selected.symbols.length,
      onReorder: (oldIndex, newIndex) =>
          ref.read(watchlistsProvider.notifier).reorder(selected.id, oldIndex, newIndex),
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Material(
          type: MaterialType.transparency,
          child: Transform.scale(scale: 1 + 0.025 * Curves.easeOut.transform(animation.value), child: child),
        ),
      ),
      itemBuilder: (context, index) {
        final symbol = selected.symbols[index];
        return _WatchlistRow(
          key: ValueKey(symbol), // identity = the stock, never the position
          symbol: symbol,
          index: index,
          editing: _editing,
          onRemove: () => _removeSymbol(selected, symbol, index),
        );
      },
    );
  }

  Widget _header(BuildContext context, WatchlistsState state, Watchlist? selected) {
    final controller = ref.read(watchlistsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ScreenHeader(
          title: 'Watchlists',
          subtitle: selected == null
              ? 'Track the stocks you care about'
              : '${selected.symbols.length} ${selected.symbols.length == 1 ? 'stock' : 'stocks'} • '
                  '${state.lists.length} ${state.lists.length == 1 ? 'list' : 'lists'}',
          actions: [
            RoundIconButton(
              icon: Icons.add_rounded,
              tooltip: 'New watchlist',
              onPressed: () => showWatchlistNameDialog(context),
            ),
          ],
        ),
        if (selected != null) ...[
          WatchlistTabs(
            lists: state.lists,
            selectedId: selected.id,
            onSelect: (id) {
              setState(() => _editing = false);
              controller.select(id);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: () => showStockPickerSheet(context, watchlistId: selected.id),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Add stocks'),
                  style: _yellowButton(),
                ),
                const Spacer(),
                if (selected.symbols.length > 1 || _editing)
                  PillChip(
                    dense: true,
                    icon: _editing ? Icons.check_rounded : Icons.edit_rounded,
                    label: _editing ? 'Done' : 'Edit',
                    selected: _editing,
                    onTap: () => setState(() => _editing = !_editing),
                  ),
                PopupMenuButton<_ListAction>(
                  tooltip: 'List options',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) => switch (action) {
                    _ListAction.rename => showWatchlistNameDialog(context, existing: selected),
                    _ListAction.delete => _confirmDelete(context, selected),
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: _ListAction.rename, child: Text('Rename')),
                    PopupMenuItem(
                      value: _ListAction.delete,
                      child: Text('Delete', style: TextStyle(color: AppColors.loss)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _emptyWatchlist(BuildContext context, Watchlist list) {
    return EmptyState(
      icon: Icons.show_chart_rounded,
      title: '${list.name} is empty',
      message: 'Add stocks from the list of 10 to watch their live prices here.',
      action: FilledButton.icon(
        onPressed: () => showStockPickerSheet(context, watchlistId: list.id),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add stocks'),
        style: _yellowButton(minWidth: 200),
      ),
    );
  }

  void _removeSymbol(Watchlist list, String symbol, int index) {
    final controller = ref.read(watchlistsProvider.notifier);
    controller.removeSymbol(list.id, symbol);
    ref.read(appMessengerProvider).show(
          'Removed $symbol from ${list.name}',
          actionLabel: 'Undo',
          onAction: () => controller.insertSymbol(list.id, symbol, index),
        );
    if (list.symbols.length <= 2) setState(() => _editing = false);
  }

  Future<void> _confirmDelete(BuildContext context, Watchlist list) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${list.name}"?'),
        content: const Text('The list is removed. Your holdings and orders are not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.loss),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(watchlistsProvider.notifier).delete(list.id);
      if (mounted) setState(() => _editing = false);
    }
  }

  static ButtonStyle _yellowButton({double minWidth = 0}) => FilledButton.styleFrom(
        backgroundColor: AppColors.yellow,
        foregroundColor: AppColors.ink,
        minimumSize: Size(minWidth, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
      );
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.editing,
    required this.onRemove,
  });

  final String symbol;
  final int index;
  final bool editing;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final card = SurfaceCard(
      padding: EdgeInsets.zero,
      radius: 22,
      child: QuoteRow(
        symbol: symbol,
        onTap: editing ? null : () => TicketScreen.open(context, symbol: symbol),
        leading: editing
            ? IconButton(
                tooltip: 'Remove $symbol',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(Icons.remove_circle_rounded, color: AppColors.loss),
              )
            : null,
        trailing: editing
            ? ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_indicator_rounded, color: AppColors.inkFaint),
                ),
              )
            : null,
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      child: editing
          ? card
          // Normal mode: long-press to drag, swipe left to remove.
          : ReorderableDelayedDragStartListener(
              index: index,
              child: Dismissible(
                key: ValueKey('dismiss-$symbol'),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => onRemove(),
                background: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.lossTint,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: 24),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.delete_outline_rounded, color: AppColors.loss),
                          SizedBox(width: 6),
                          Text('Remove', style: TextStyle(color: AppColors.loss, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ),
                child: card,
              ),
            ),
    );
  }
}
