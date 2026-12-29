import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../providers/nav_providers.dart' show SidePanel, coverPanelProvider, sidePanelProvider;
import '../theme/tokens.dart';

double sidePanelWidthFor(double window) =>
    window >= CcDims.xlBreakpoint ? CcDims.sidePanelWidthXl : CcDims.sidePanelWidth;

/// How a [window] is shared out. The page comes first: the sidebar gives up its
/// labels to make room for the panel, then the panel covers the page.
({bool rail, bool canExpand, bool panelOver, double page}) shellLayout(
  double window,
  SidePanel panel, {
  required bool collapsed,
}) {
  final open = panel != SidePanel.none;
  final panelWidth = open ? sidePanelWidthFor(window) : 0.0;
  bool fits(double sidebar) => !open || window - sidebar - panelWidth >= CcDims.pageMin;
  final canExpand = window >= CcDims.sidebarBreakpoint && fits(CcDims.sidebarWidth);
  final rail = collapsed || !canExpand;
  final sidebar = rail ? CcDims.sidebarCollapsedWidth : CcDims.sidebarWidth;
  final over = !fits(sidebar);
  return (rail: rail, canExpand: canExpand, panelOver: over, page: window - sidebar - (over ? 0 : panelWidth));
}

({bool rail, bool canExpand, bool panelOver, double page}) currentShellLayout(BuildContext context, WidgetRef ref) =>
    shellLayout(context.windowWidth, _onScreen(context, ref.read), collapsed: false);

bool _canDock(double window) => !shellLayout(window, SidePanel.queue, collapsed: false).panelOver;

/// The panel on screen: the saved choice only where it can dock, else what the
/// user opened over the page.
SidePanel _onScreen(BuildContext context, T Function<T>(ProviderListenable<T>) get) {
  final saved = get(sidePanelProvider);
  final cover = get(coverPanelProvider);
  final notes = get(coverPanelProvider.notifier);
  final room = _canDock(context.windowWidth);
  if (cover != SidePanel.none) {
    if (room) notes.docked = true;
    if (room || !notes.docked) return cover;
  }
  return room ? saved : SidePanel.none;
}

SidePanel watchSidePanel(BuildContext context, WidgetRef ref) => _onScreen(context, ref.watch);

/// A panel button or shortcut: saved where the panel docks, not where it covers.
void toggleSidePanel(BuildContext context, WidgetRef ref, SidePanel panel) {
  if (_onScreen(context, ref.read) == panel) return closeSidePanel(context, ref);
  final cover = ref.read(coverPanelProvider.notifier);
  if (_canDock(context.windowWidth)) {
    cover.show(SidePanel.none);
    ref.read(sidePanelProvider.notifier).set(panel);
  } else {
    cover.show(panel);
  }
}

/// Closing a docked panel is a choice and is saved; a covering one only hides.
void closeSidePanel(BuildContext context, WidgetRef ref) {
  ref.read(coverPanelProvider.notifier).show(SidePanel.none);
  if (_canDock(context.windowWidth)) ref.read(sidePanelProvider.notifier).close();
}

/// Closes the side panel if it hides the page; true when it did.
bool closeCoveringPanel(BuildContext context, WidgetRef ref) {
  final over = context.windowWidth >= CcDims.shellBreakpoint && currentShellLayout(context, ref).panelOver;
  if (over) closeSidePanel(context, ref);
  return over;
}
