import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/nav_providers.dart';
import '../../providers/ui_providers.dart' show searchFocusProvider;

/// Opens pages inside the tab's own navigator so the mini-player and the
/// bottom bar stay on screen.
abstract final class ShellNav {
  /// In the current tab. Called from a page already inside a tab navigator it
  /// is the same as `Navigator.of(context).push`.
  static Future<T?> open<T>(BuildContext context, Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

  /// Pushes [page] as the route [name], unless that one is already on top of [nav].
  static void pushOnce(NavigatorState nav, Widget page, String name) {
    Route<dynamic>? top;
    nav.popUntil((r) {
      top = r;
      return true;
    });
    if (top?.settings.name == name) return;
    nav.push(MaterialPageRoute<void>(settings: RouteSettings(name: name), builder: (_) => page));
  }

  /// From the root overlay (a menu's host, no tab navigator above [context]):
  /// in the active tab so the shell stays on screen, or on the root navigator
  /// when a root route (Now Playing) already covers the shell.
  static Future<T?> openOnTop<T>(BuildContext context, WidgetRef ref, Widget page) {
    final root = Navigator.of(context, rootNavigator: true);
    final tab = ref.read(tabNavigatorKeysProvider)[ref.read(navIndexProvider)].currentState;
    return (root.canPop() || tab == null ? root : tab).push<T>(MaterialPageRoute<T>(builder: (_) => page));
  }

  /// True when a page pushed above the tab's root guards its exit (unsaved
  /// edits, a running job). The root itself may guard (the Library lens): it
  /// does not count.
  static bool pageGuardsExit(NavigatorState? nav) {
    if (nav == null || !nav.canPop()) return false;
    var guarded = false;
    nav.popUntil((r) {
      guarded = r.popDisposition == RoutePopDisposition.doNotPop;
      return true;
    });
    return guarded;
  }

  /// Re-selecting the active tab: back to its root, but a guarding page gets
  /// to ask first (its own PopScope runs).
  static void popToRoot(NavigatorState? nav) {
    if (nav == null) return;
    if (pageGuardsExit(nav)) {
      nav.maybePop();
    } else {
      nav.popUntil((r) => r.isFirst);
    }
  }

  /// From anywhere (Now Playing, lyrics, other tabs): closes the routes above
  /// the shell, switches to Library and pushes [page] there ([name]: only if not already on top).
  static void openInLibrary(BuildContext context, WidgetRef ref, Widget page, {String? name}) {
    final root = Navigator.of(context, rootNavigator: true);
    root.popUntil((r) => r.isFirst);
    ref.read(navIndexProvider.notifier).set(NavTab.library.index);
    final nav = ref
        .read(tabNavigatorKeysProvider)[NavTab.library.index]
        .currentState;
    if (nav == null) return;
    if (name != null) return pushOnce(nav, page, name);
    nav.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /// The Library tab on its root, closing the routes above the shell.
  static void showLibrary(BuildContext context, WidgetRef ref) {
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    ref.read(tabNavigatorKeysProvider)[NavTab.library.index].currentState?.popUntil((r) => r.isFirst);
    ref.read(navIndexProvider.notifier).set(NavTab.library.index);
  }

  /// Same as [openInLibrary] but for the Home tab (a tap on a notification).
  static void openInHome(BuildContext context, WidgetRef ref, Widget page) {
    final root = Navigator.of(context, rootNavigator: true);
    root.popUntil((r) => r.isFirst);
    ref.read(navIndexProvider.notifier).set(NavTab.home.index);
    final nav = ref.read(tabNavigatorKeysProvider)[NavTab.home.index].currentState;
    nav?.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /// Same as [openInLibrary] but for the Search tab, on [section].
  static void showSearch(BuildContext context, WidgetRef ref, {SearchSection section = SearchSection.music, bool focus = false}) {
    final root = Navigator.of(context, rootNavigator: true);
    root.popUntil((r) => r.isFirst);
    // A page may sit above Search: the field is on its root.
    ref.read(tabNavigatorKeysProvider)[NavTab.search.index].currentState?.popUntil((r) => r.isFirst);
    ref.read(searchSectionProvider.notifier).set(section);
    ref.read(navIndexProvider.notifier).set(NavTab.search.index);
    if (!focus) return;
    // Read now: the caller's page goes away with its tab.
    final node = ref.read(searchFocusProvider(section));
    WidgetsBinding.instance.addPostFrameCallback((_) => node.requestFocus());
  }
}
