import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/nav_providers.dart' show SidePanel, sidePanelProvider;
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
    shellLayout(context.windowWidth, ref.read(sidePanelProvider), collapsed: false);

/// Closes the side panel if it hides the page; true when it did.
bool closeCoveringPanel(BuildContext context, WidgetRef ref) {
  final over = context.windowWidth >= CcDims.shellBreakpoint && currentShellLayout(context, ref).panelOver;
  if (over) ref.read(sidePanelProvider.notifier).close();
  return over;
}
