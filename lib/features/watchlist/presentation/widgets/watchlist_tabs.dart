import 'package:flutter/material.dart';

import '../../../../core/widgets/pill_chip.dart';
import '../../domain/watchlist.dart';

/// Horizontally scrolling pills, one per watchlist (like the "June ▾" pill in
/// the reference). Scrolls edge to edge, so any number of lists fits.
class WatchlistTabs extends StatelessWidget {
  const WatchlistTabs({
    super.key,
    required this.lists,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Watchlist> lists;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final list in lists) ...[
            PillChip(
              label: list.name,
              selected: list.id == selectedId,
              onTap: () => onSelect(list.id),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
