import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTab {
  market('Market', Icons.candlestick_chart_rounded),
  watchlist('Watchlist', Icons.star_rounded),
  holdings('Holdings', Icons.pie_chart_rounded),
  orders('Orders', Icons.receipt_long_rounded);

  const AppTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Which bottom-navigation tab is showing. A provider (not widget state) so any
/// screen — e.g. the order confirmation — can send the user to another tab.
final selectedTabProvider = NotifierProvider<SelectedTabController, AppTab>(SelectedTabController.new);

class SelectedTabController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.market;

  void select(AppTab tab) => state = tab;
}
