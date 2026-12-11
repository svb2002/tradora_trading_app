import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'app_tab.dart';

/// Floating near-black pill with a yellow "active" capsule, as in the reference.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.selected, required this.onSelected});

  static const double height = 66;
  static const double _gap = 14;

  /// Space a scrollable screen should leave at its bottom so nothing hides
  /// behind the floating bar.
  static double reservedHeight(BuildContext context) =>
      height + _gap + MediaQuery.paddingOf(context).bottom + 20;

  final AppTab selected;
  final ValueChanged<AppTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset > 0 ? bottomInset : _gap),
      child: Container(
        height: height,
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.navDark,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.navDark.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const collapsed = 52.0;
            final expanded = constraints.maxWidth - collapsed * (AppTab.values.length - 1);
            return Row(
              children: [
                for (final tab in AppTab.values)
                  _NavItem(
                    tab: tab,
                    selected: tab == selected,
                    width: tab == selected ? expanded : collapsed,
                    onTap: () => onSelected(tab),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: width,
            height: 52,
            decoration: BoxDecoration(
              color: selected ? AppColors.yellow : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: ClipRect(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(tab.icon, size: 22, color: selected ? AppColors.ink : Colors.white60),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
