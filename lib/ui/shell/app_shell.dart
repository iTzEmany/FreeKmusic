import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;


import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kBackMouseButton, kForwardMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/fire_and_log.dart';
import '../../core/platform.dart';
import '../../providers/library_providers.dart';
import '../../providers/nav_providers.dart';
import '../../providers/settings_save.dart' show settingsSaveFailedProvider;
import '../../providers/karaoke_providers.dart' show karaokeReminderProvider, setKaraokeOn;
import '../../providers/permission_providers.dart';
import '../../services/audio/codecore_audio_handler.dart' show PlaybackFailureReason;
import '../../providers/player_providers.dart';
import '../../data/repositories/track_kinds.dart' show isEpisodeTrack;
import '../../providers/player_streams.dart' show audioHandlerProvider, playerFailuresProvider;
import '../../providers/pending_playlist_adds.dart';
import '../../providers/preview_providers.dart';
import '../../providers/shuffle_plus_providers.dart';
import '../../services/shuffle_plus/shuffle_plus_controller.dart'
    show ShufflePlusNotice;
import '../../providers/app_restart_provider.dart' show quitAppProvider;
import '../../providers/tray_providers.dart' show trayServiceProvider;
import '../../providers/ui_providers.dart';
import '../screens/settings/settings_screen.dart';
import '../../providers/youtube_providers.dart' show ytDlpStatusProvider;
import '../screens/library/library_screen.dart';
import '../screens/jam/jam_requests_notice.dart';
import '../screens/jam/speaker_notices.dart';
import '../screens/search/search_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/now_playing/panel_ids.dart';
import '../screens/now_playing/player_panels.dart' show showPlayerPanels;
import '../screens/releases/new_releases_screen.dart';
import '../../providers/releases_providers.dart' show launchTargetProvider;
import 'incoming_handler.dart';
import 'shell_layout.dart';
import 'shazam_share.dart' show openSearchWith;
import '../screens/podcast/episode_actions.dart' show showEpisodeActions;
import '../screens/podcast/liked_episodes_screen.dart';
import 'shell_nav.dart';
import 'shortcuts_overlay.dart' show showShortcutsOverlay;
import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';
import '../screens/devices/continue_ui.dart';
import '../widgets/enrich_result_listener.dart';
import '../widgets/import_event_listener.dart';
import 'bottom_bar.dart';
import 'desktop_player_bar.dart';
import 'desktop_sidebar.dart';
import 'shell_keys.dart';
import 'side_panel.dart';
import '../widgets/motion.dart';
import '../widgets/playback_reason_text.dart';
import '../widgets/show_msg.dart';

/// Ctrl+F searches the Library when there is no online Search or it is the
/// current tab; elsewhere it opens Search.
@visibleForTesting
bool ctrlFTargetsLibrary({required bool youtube, required int tab}) =>
    !youtube || tab == NavTab.library.index;

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  /// One handler per [ShortcutAction]; the keys come from the table.
  ({
    Map<ShortcutActivator, VoidCallback> bindings,
    Set<ShortcutActivator> textOnly,
    Set<ShortcutActivator> repeatable,
  })
  _shortcuts(
    BuildContext context,
    WidgetRef ref, {
    required bool preview,
    required bool wide,
    required bool panelOver,
  }) {
    ForwardStack stack() => ref.read(forwardStacksProvider)[ref.read(navIndexProvider)];
    final ctrl = ref.read(playerControllerProvider);
    final vol = ref.read(volumeProvider.notifier);

    void bump(double d) =>
        vol.set((ref.read(volumeProvider) + d).clamp(0.0, 1.0));

    void goTab(NavTab t) {
      closeCoveringPanel(context, ref);
      ShellNav.popToRoot(ref.read(tabNavigatorKeysProvider)[t.index].currentState);
      ref.read(navIndexProvider.notifier).set(t.index);
    }

    Future<void> toggleFullScreen() async {
      final host = ref.read(trayServiceProvider)?.host;
      try {
        await host?.setFullScreen(!await host.isFullScreen());
      } on Object catch (e, st) {
        AppLog.w('full screen not changed', e, st);
      }
    }

    void goSearch() {
      closeCoveringPanel(context, ref);
      ref.read(searchSectionProvider.notifier).set(SearchSection.music);
      ref.read(tabNavigatorKeysProvider)[NavTab.search.index].currentState?.popUntil((r) => r.isFirst);
      ref.read(navIndexProvider.notifier).set(NavTab.search.index);
    }

    void search() {
      if (ctrlFTargetsLibrary(
        youtube: ref.read(searchHasMusicProvider),
        tab: ref.read(navIndexProvider),
      )) {
        // Behind a covering panel the lens gets its focus back only after the frame.
        final ready = !closeCoveringPanel(context, ref) && ref.read(navIndexProvider) == NavTab.library.index;
        final nav = ref.read(tabNavigatorKeysProvider)[NavTab.library.index];
        // An album or a list may sit above the Library: the lens is on its root.
        nav.currentState?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.library.index);
        void request() =>
            ref.read(librarySearchRequestProvider.notifier).request();
        if (ready) {
          request();
        } else {
          // The tab may only mount after the frame and must hear the request.
          WidgetsBinding.instance.addPostFrameCallback((_) => request());
          WidgetsBinding.instance.scheduleFrame();
        }
        return;
      }
      goSearch();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(searchFocusProvider(SearchSection.music)).requestFocus(),
      );
    }

    // D-732: Search with the link on the clipboard; anything else opens Search empty.
    Future<void> pasteLink() async {
      if (!ref.read(searchHasMusicProvider)) return showMsg(context, context.l10n.searchNoMusic);
      var text = '';
      try {
        text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
      } on Object catch (e, st) {
        AppLog.w('clipboard unreadable', e, st);
      }
      goSearch();
      final uri = Uri.tryParse(text);
      if (uri != null && uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https')) {
        if (context.mounted) openSearchWith(context, ref, text);
      } else {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(searchFocusProvider(SearchSection.music)).requestFocus(),
        );
      }
    }

    void skipEpisode({required bool forward}) {
      final h = ref.read(audioHandlerProvider);
      if (!isEpisodeTrack(h.currentTrack)) return;
      forward ? h.fastForward() : h.rewind();
    }

    final k = shortcutBindings({
      ShortcutAction.playPause: ctrl.togglePlayPause,
      ShortcutAction.previous: ctrl.previous,
      ShortcutAction.next: ctrl.next,
      // Episodes only: a song keeps its place.
      ShortcutAction.skipBack: () => skipEpisode(forward: false),
      ShortcutAction.skipAhead: () => skipEpisode(forward: true),
      ShortcutAction.volumeDown: () => bump(-0.05),
      ShortcutAction.volumeUp: () => bump(0.05),
      ShortcutAction.back: () => closeCoveringPanel(context, ref) ? null : stack().back(),
      ShortcutAction.forward: () => stack().forward(),
      ShortcutAction.reload: ref.read(reloadRequestProvider.notifier).request,
      ShortcutAction.mute: vol.toggleMute,
      ShortcutAction.queue: () => wide
          ? ref.read(sidePanelProvider.notifier).toggle(SidePanel.queue)
          : _openQueue(context),
      ShortcutAction.home: () => goTab(NavTab.home),
      ShortcutAction.searchTab: () => goTab(NavTab.search),
      ShortcutAction.library: () => goTab(NavTab.library),
      ShortcutAction.settings: () => goTab(NavTab.settings),
      ShortcutAction.sidebar: () {
        if (currentShellLayout(context, ref).canExpand) ref.read(sidebarCollapsedProvider.notifier).toggle();
      },
      ShortcutAction.fullScreen: toggleFullScreen,
      ShortcutAction.search: search,
      ShortcutAction.pasteLink: () => unawaited(pasteLink()),
      ShortcutAction.shortcuts: () => unawaited(showShortcutsOverlay(context)),
      ShortcutAction.quit: () => unawaited(ref.read(quitAppProvider)()),
    });
    return (
      textOnly: k.textOnly,
      repeatable: k.repeatable,
      bindings: {
      ...k.bindings,
      // Hardware media keys (delivered to the focused window).
      const SingleActivator(LogicalKeyboardKey.mediaPlayPause):
          ctrl.togglePlayPause,
      const SingleActivator(LogicalKeyboardKey.mediaTrackNext): ctrl.next,
      const SingleActivator(LogicalKeyboardKey.mediaTrackPrevious):
          ctrl.previous,
      // Ends a 20 s preview started from the menu. Only bound while one
      // runs: ShellKeys would swallow the Esc a sheet in a tab needs.
      if (preview)
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            ref.read(previewProvider.notifier).stop()
      else if (panelOver)
        const SingleActivator(LogicalKeyboardKey.escape): ref.read(sidePanelProvider.notifier).close,
      },
    );
  }

  static void _openQueue(BuildContext context) =>
      fireAndLog(showPlayerPanels(context, PlayerPanel.queue), 'open the queue');

  void _listenTabReset(BuildContext context, WidgetRef ref, List<GlobalKey<NavigatorState>> keys) {
    // Leaving a tab sends it back to its first state; the tab being entered
    // is untouched, so a page pushed there right after (openInLibrary) stays.
    ref.listen(navIndexProvider, (prev, next) {
      if (prev == null || prev == next) return;
      closeCoveringPanel(context, ref);
      // A page pushed in the tab that guards its exit keeps the tab as it is.
      if (ShellNav.pageGuardsExit(keys[prev].currentState)) return;
      ref.read(tabNavigatorKeysProvider.notifier).reset(prev);
      if (prev == NavTab.search.index) {
        for (final s in SearchSection.values) {
          ref.read(searchControllerProvider(s)).clear();
        }
        ref.invalidate(searchSectionProvider);
      }
      if (prev == NavTab.library.index) {
        ref.invalidate(libraryFilterProvider); // every screen's filter (D-392)
      }
    });
  }

  Widget _phoneShell(Widget body, List<BottomBarItem> items, int index, void Function(int) select) {
    // extendBody: the body runs under the dock, and the Scaffold gives it the
    // dock's height as MediaQuery.padding.bottom, the one inset lists read.
    return Scaffold(
      extendBody: true,
      // viewPadding follows the dock too: nested Scaffolds lift their FABs
      // by it, not by padding.
      body: Builder(
        builder: (c) {
          final mq = MediaQuery.of(c);
          return MediaQuery(
            data: mq.copyWith(
              viewPadding: mq.viewPadding.copyWith(
                bottom: math.max(mq.viewPadding.bottom, mq.padding.bottom),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Expanded(child: body),
                  const EnrichResultListener(),
                  const ContinueArrivalListener(),
                  const ImportEventListener(),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SpeakerAwayNotice(),
          const JamInviteBanner(),
          // Own layer: the dot, ink and mini player repaint only the dock, and the
          // engine can cache it while the page under it animates.
          RepaintBoundary(
            child: Builder(
              builder: (c) => ShellDock(items: items, selected: index, onSelect: select, onQueue: () => _openQueue(c)),
            ),
          ),
        ],
      ),
    );
  }

  void _onPointerDown(BuildContext context, WidgetRef ref, PointerDownEvent e) {
        // Mouse side buttons: back (as Alt+Left) and forward.
        final i = ref.read(navIndexProvider);
        if (e.buttons == kBackMouseButton) {
          if (!closeCoveringPanel(context, ref)) ref.read(forwardStacksProvider)[i].back();
        } else if (e.buttons == kForwardMouseButton) {
          ref.read(forwardStacksProvider)[i].forward();
        }
        if (ref.read(previewProvider).active) {
          ref.read(previewProvider.notifier).stop();
        }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _listen(context, ref);
    final index = ref.watch(navIndexProvider);
    final keys = ref.watch(tabNavigatorKeysProvider);
    _listenTabReset(context, ref, keys);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= CcDims.shellBreakpoint;
    final l = context.l10n;
    void select(int i) {
      if (i == index) ShellNav.popToRoot(keys[i].currentState);
      if (i != index) ref.read(navIndexProvider.notifier).set(i);
    }

    final items = [
      BottomBarItem(Icons.home_outlined, Icons.home_rounded, l.navHome),
      BottomBarItem(Icons.search_rounded, Icons.search_rounded, l.navSearch),
      BottomBarItem(
        Icons.library_music_outlined,
        Icons.library_music_rounded,
        l.navLibrary,
      ),
      BottomBarItem(Icons.settings_outlined, Icons.settings_rounded, l.navSettings),
    ];
    Widget tab(int i, Widget root) => Navigator(
      key: keys[i],
      // A page opened from Search or the lens takes the keyboard down, and Back does not bring it up.
      observers: [
        _OnPush(() => closeCoveringPanel(context, ref)),
        if (i == NavTab.search.index)
          _OnPush(() {
            for (final s in SearchSection.values) {
              ref.read(searchFocusProvider(s)).unfocus();
            }
          }),
        if (i == NavTab.library.index)
          _OnPush(ref.read(librarySearchFocusProvider).unfocus),
        ref.read(forwardStacksProvider)[i],
      ],
      onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => root),
    );
    final body = TabFade(
      child: IndexedStack(
        index: index,
        // Offstage does not stop tickers: a hidden tab's spinner would keep
        // repainting the whole stack.
        children: [
          for (final (i, page) in [
            (NavTab.home.index, const HomeScreen()),
            (NavTab.search.index, const SearchScreen()),
            (NavTab.library.index, const LibraryScreen()),
            (NavTab.settings.index, const Scaffold(backgroundColor: Colors.transparent, body: SettingsScreen())),
          ])
            TickerMode(enabled: i == index, child: tab(i, page)),
        ],
      ),
    );
    Widget content;
    if (wide) {
      content = _WideShell(body: body);
    } else {
      content = _phoneShell(body, items, index, select);
    }
    // Android back: keyboard, nested navigator, Home, then leave the app.
    content = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || closeCoveringPanel(context, ref)) return;
        // The Search field with the keyboard up: Back only hides the
        // keyboard. (View, not MediaQuery: no rebuild on each keyboard frame.)
        if (!wide &&
            index == NavTab.search.index &&
            View.of(context).viewInsets.bottom > 0) {
          ref.read(searchFocusProvider(ref.read(searchSectionProvider))).unfocus();
          return;
        }
        final nav = keys[index].currentState;
        // maybePop (not pop) so a page's own PopScope, e.g. a selection that
        // Back must end first, is consulted.
        if (nav != null && await nav.maybePop()) {
          return;
        } else if (index != 0) {
          ref.read(navIndexProvider.notifier).set(0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: content,
    );
    if (isDesktop) {
      final sk = _shortcuts(
        context,
        ref,
        preview: ref.watch(previewProvider.select((p) => p.active)),
        wide: wide,
        panelOver: wide && shellLayout(width, ref.watch(sidePanelProvider), collapsed: false).panelOver,
      );
      content = ShellKeys(
        bindings: sk.bindings,
        textOnly: sk.textOnly,
        repeatable: sk.repeatable,
        // Any click ends a preview started from the menu.
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _onPointerDown(context, ref, e),
          child: content,
        ),
      );
    }
    // Outermost: it survives the switch between the narrow and the wide shell.
    return JamRequestsListener(child: content);
  }

  void _listen(BuildContext context, WidgetRef ref) {
    // Desktop only: starts the yt-dlp version check at launch (Android would
    // have to boot its embedded Python for it).
    if (isDesktop) ref.listen(ytDlpStatusProvider, (_, _) {});
    ref.listen(playerFailuresProvider, (_, next) {
      final f = next.value;
      if (f == null) return;
      final l = context.l10n;
      if (f.reason == PlaybackFailureReason.permissionDenied) {
        unawaited(ref.read(audioPermissionProvider.notifier).refresh());
        showMsg(
          context,
          l.permissionDenied,
          action: SnackBarAction(
            label: l.grantPermission,
            onPressed: ref.read(audioPermissionProvider.notifier).grant,
          ),
        );
        return;
      }
      // Errors in a row replace one another: the count, not a popup each (D-679).
      showMsg(
        context,
        f.streak >= 2
            ? l.playbackErrorsInRow(f.streak)
            : l.playbackError(playbackReasonText(l, f.reason), f.title ?? ''),
      );
    });
    // F-1109: once per streak of failed settings writes; the next change retries.
    ref.listen(settingsSaveFailedProvider, (_, failed) {
      if (failed) showMsg(context, context.l10n.settingsNotSaved, persist: true);
    });
    // D-685: karaoke on for 20 minutes without being used.
    // «Apri» after an episode's heart in a player (266.8).
    ref.listen(openLikedEpisodesProvider, (_, _) {
      ShellNav.openInLibrary(context, ref, const LikedEpisodesScreen(onMenu: showEpisodeActions), name: kLikedEpisodesRoute);
    });
    ref.listen(karaokeReminderProvider, (prev, next) {
      if (next <= (prev ?? 0)) return;
      final l = context.l10n;
      showMsg(
        context,
        l.karaokeIdleReminder,
        action: SnackBarAction(label: l.karaokeTurnOff, onPressed: () => setKaraokeOn(ref, false)),
      );
    });
    // Shuffle+ runs while the shell is up; a suggestion downloaded "into a
    // playlist" joins it when the file lands.
    ref.watch(shufflePlusProvider);
    ref.watch(pendingPlaylistAddsProvider);
    ref.listen(shufflePlusNoticesProvider, (_, next) {
      final n = next.value;
      if (n == null) return;
      final l = context.l10n;
      showMsg(context, switch (n) {
        ShufflePlusNotice.rateLimited => l.shufflePlusNoticeRateLimited,
        ShufflePlusNotice.tooManyErrors => l.shufflePlusNoticeTooManyErrors,
      });
    });
    // A tap on the «Nuove uscite» notification opens that page.
    ref.listen(launchTargetProvider, (_, next) {
      if (next.value?.name != 'releases') return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ShellNav.openInHome(context, ref, const NewReleasesScreen());
        }
      });
    });
    listenIncoming(context, ref);
    listenShellPrompts(context, ref);
  }
}

/// Sidebar, page, side panel and player bar: computers and wide screens.
class _WideShell extends ConsumerWidget {
  const _WideShell({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mq = MediaQuery.of(context);
    final width = mq.size.width;
    final panel = ref.watch(sidePanelProvider);
    final layout = shellLayout(width, panel, collapsed: ref.watch(sidebarCollapsedProvider));
    // A vertical hinge must not cut the sidebar: the content starts after it.
    final hinge = mq.displayFeatures
        .where(
          (f) =>
              (f.type == DisplayFeatureType.hinge ||
                  f.type == DisplayFeatureType.fold) &&
              f.bounds.height >= mq.size.height * 0.9 &&
              f.bounds.width < width / 3,
        )
        .firstOrNull;
    final sidebarWidth = layout.rail
        ? CcDims.sidebarCollapsedWidth
        : CcDims.sidebarWidth;
    final inset = hinge != null && hinge.bounds.left < sidebarWidth
        ? hinge.bounds.right
        : 0.0;
    final page = layout.page - inset;
    final over = layout.panelOver;
    // One key: docked or over the page, the panel keeps its scroll.
    final side = SidePanelView(key: GlobalObjectKey(context), panel: panel);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(left: inset),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    DesktopSidebar(
                      collapsed: layout.rail,
                      onToggle: layout.canExpand ? ref.read(sidebarCollapsedProvider.notifier).toggle : null,
                    ),
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ExcludeFocus(
                            excluding: over,
                            child: Column(
                              children: [
                                Expanded(
                                  // Pages choose their layout by MediaQuery: they get their own
                                  // room, as wide as a wide window once it is enough for it.
                                  child: MediaQuery(
                                    data: MediaQuery.of(context).copyWith(
                                      size: Size(
                                        page >= CcDims.pageWide ? math.max(page, CcDims.wideBreakpoint) : page,
                                        mq.size.height,
                                      ),
                                    ),
                                    child: body,
                                  ),
                                ),
                                const EnrichResultListener(),
                                const ContinueArrivalListener(),
                                const ImportEventListener(),
                              ],
                            ),
                          ),
                          if (over) ...[
                            ModalBarrier(
                              color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.56),
                              semanticsLabel: context.l10n.close,
                              onDismiss: ref.read(sidePanelProvider.notifier).close,
                            ),
                            Align(alignment: Alignment.centerRight, child: side),
                          ],
                        ],
                      ),
                    ),
                    if (panel != SidePanel.none && !over) side,
                  ],
                ),
              ),
              const SpeakerAwayNotice(),
              const JamInviteBanner(),
              const DesktopPlayerBar(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnPush extends NavigatorObserver {
  _OnPush(this.onPush);

  final VoidCallback onPush;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // The tab's root route is pushed while the navigator builds.
    if (previousRoute != null) onPush();
  }
}
