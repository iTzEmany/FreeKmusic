import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import '../screens/share/pairing_dialogs.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kBackMouseButton, kForwardMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../core/platform.dart';
import '../../providers/move_providers.dart' show moveProvider, MovePhase;
import '../../providers/library_providers.dart';
import '../../providers/nav_providers.dart';
import '../../providers/settings_save.dart' show settingsSaveFailedProvider;
import '../../providers/karaoke_providers.dart' show karaokeReminderProvider, setKaraokeOn;
import '../../providers/permission_providers.dart';
import '../../services/audio/codecore_audio_handler.dart' show PlaybackFailureReason;
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show playerFailuresProvider;
import '../../providers/pending_playlist_adds.dart';
import '../../providers/preview_providers.dart';
import '../../providers/shuffle_plus_providers.dart';
import '../../services/shuffle_plus/shuffle_plus_controller.dart'
    show ShufflePlusNotice;
import '../../providers/app_restart_provider.dart' show quitAppProvider;
import '../../providers/ui_providers.dart';
import '../screens/settings/settings_screen.dart';
import '../widgets/cc_app_bar.dart' show CcAppBar;
import '../../providers/youtube_providers.dart' show ytDlpStatusProvider;
import '../screens/library/library_screen.dart';
import '../screens/memory/memory_screen.dart';
import '../screens/share/incoming_offer_dialog.dart';
import '../../providers/jam_providers.dart';
import '../../providers/jam_remote_providers.dart' show jamBridgeProvider;
import '../../providers/share_hub.dart';
import '../screens/jam/jam_request_dialog.dart';
import '../screens/jam/speaker_notices.dart';
import '../screens/jam/speaker_sheets.dart';
import '../../providers/speaker_providers.dart';
import '../screens/search/search_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/releases/new_releases_screen.dart';
import '../../providers/open_files_providers.dart' show openFilesProvider;
import '../../providers/exportify_providers.dart' show incomingAudioProvider, incomingPathProvider, incomingTextProvider;
import '../../providers/releases_providers.dart' show launchTargetProvider;
import '../screens/import/import_flow.dart' show openImportFile;
import '../../services/online/search/shared_text.dart';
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
import 'shared_collection_import.dart';
import 'shazam_share.dart';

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
  }) {
    ForwardStack stack() => ref.read(forwardStacksProvider)[ref.read(navIndexProvider)];
    final ctrl = ref.read(playerControllerProvider);
    final vol = ref.read(volumeProvider.notifier);

    void bump(double d) =>
        vol.set((ref.read(volumeProvider) + d).clamp(0.0, 1.0));

    void goSearch() {
      ref.read(tabNavigatorKeysProvider)[NavTab.search.index].currentState?.popUntil((r) => r.isFirst);
      ref.read(navIndexProvider.notifier).set(NavTab.search.index);
    }

    void search() {
      if (ctrlFTargetsLibrary(
        youtube: kEnableYoutube,
        tab: ref.read(navIndexProvider),
      )) {
        final wasLibrary = ref.read(navIndexProvider) == NavTab.library.index;
        final nav = ref.read(tabNavigatorKeysProvider)[NavTab.library.index];
        // An album or a list may sit above the Library: the lens is on its root.
        nav.currentState?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.library.index);
        void request() =>
            ref.read(librarySearchRequestProvider.notifier).request();
        if (wasLibrary) {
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
        (_) => ref.read(searchFocusProvider).requestFocus(),
      );
    }

    // D-732: Search with the link on the clipboard; anything else opens Search empty.
    Future<void> pasteLink() async {
      var text = '';
      try {
        text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
      } on Object catch (e, st) {
        AppLog.w('clipboard unreadable', e, st);
      }
      goSearch();
      final uri = Uri.tryParse(text);
      if (uri != null && uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https')) {
        ref.read(searchPrefillProvider.notifier).set(text);
      } else {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(searchFocusProvider).requestFocus(),
        );
      }
    }

    final k = shortcutBindings({
      ShortcutAction.playPause: ctrl.togglePlayPause,
      ShortcutAction.previous: ctrl.previous,
      ShortcutAction.next: ctrl.next,
      ShortcutAction.volumeDown: () => bump(-0.05),
      ShortcutAction.volumeUp: () => bump(0.05),
      ShortcutAction.back: () => stack().back(),
      ShortcutAction.forward: () => stack().forward(),
      ShortcutAction.reload: ref.read(reloadRequestProvider.notifier).request,
      ShortcutAction.settings: () => ShellNav.openInHome(
        context,
        ref,
        Scaffold(
          appBar: CcAppBar(title: context.l10n.navSettings),
          body: const SettingsScreen(),
        ),
      ),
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
            ref.read(previewProvider.notifier).stop(),
      },
    );
  }

  void _listenTabReset(WidgetRef ref, List<GlobalKey<NavigatorState>> keys) {
    // Leaving a tab sends it back to its first state; the tab being entered
    // is untouched, so a page pushed there right after (openInLibrary) stays.
    ref.listen(navIndexProvider, (prev, next) {
      if (prev == null || prev == next) return;
      // A page pushed in the tab that guards its exit keeps the tab as it is.
      if (ShellNav.pageGuardsExit(keys[prev].currentState)) return;
      ref.read(tabNavigatorKeysProvider.notifier).reset(prev);
      if (prev == NavTab.search.index) {
        ref.read(searchControllerProvider).clear();
      }
      if (prev == NavTab.library.index) {
        ref.invalidate(trackQueryProvider(false));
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
            child: ShellDock(items: items, selected: index, onSelect: select),
          ),
        ],
      ),
    );
  }

  void _onPointerDown(WidgetRef ref, PointerDownEvent e) {
        // Mouse side buttons: back (as Alt+Left) and forward.
        final i = ref.read(navIndexProvider);
        if (e.buttons == kBackMouseButton) {
          ref.read(forwardStacksProvider)[i].back();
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
    _listenTabReset(ref, keys);
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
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
      BottomBarItem(Icons.storage_outlined, Icons.storage_rounded, l.navMemory),
    ];
    Widget tab(int i, Widget root) => Navigator(
      key: keys[i],
      // A page opened from Search takes the keyboard down, and Back does not bring it up.
      observers: [
        if (i == NavTab.search.index)
          _UnfocusOnPush(ref.read(searchFocusProvider).unfocus),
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
            (NavTab.memory.index, const MemoryScreen()),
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
        if (didPop) return;
        // The Search field with the keyboard up: Back only hides the
        // keyboard. (View, not MediaQuery: no rebuild on each keyboard frame.)
        if (!wide &&
            index == NavTab.search.index &&
            View.of(context).viewInsets.bottom > 0) {
          ref.read(searchFocusProvider).unfocus();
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
      );
      content = ShellKeys(
        bindings: sk.bindings,
        textOnly: sk.textOnly,
        repeatable: sk.repeatable,
        // Any click ends a preview started from the menu.
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _onPointerDown(ref, e),
          child: content,
        ),
      );
    }
    return content;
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
    // A ZIP/CSV opened with Codecore from another app (Android).
    ref.listen(incomingPathProvider, (_, next) {
      final path = next.value;
      if (path == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) openImportFile(context, ref, path);
      });
    });
    // Audio opened with «Apri con» (Android): plays through OpenFiles, like on the computer.
    ref.listen(incomingAudioProvider, (_, next) {
      final paths = next.value;
      if (paths == null) return;
      ref.read(openFilesProvider).handle(paths).catchError((Object e, StackTrace st) {
        AppLog.w('open-with audio failed', e, st);
      });
    });
    // Text shared from another app: a link opens like a pasted one in Cerca.
    ref.listen(incomingTextProvider, (_, next) {
      final text = next.value?.text;
      if (text == null) return;
      final shared = routeSharedText(text);
      final query = switch (shared) {
        SharedLink(:final url) => url,
        PlainShare(text: final t) => t,
        ShazamShare() || SharedCollection() || InvalidShareLink() => '',
      };
      if (shared is SharedCollection || shared is InvalidShareLink) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) handleSharedPage(context, ref, shared);
        });
        return;
      }
      if (shared is ShazamShare) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) handleShazamShare(context, ref, shared);
        });
        return;
      }
      if (query.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) openSearchWith(context, ref, query);
      });
    });
    ref.listen(shareOffersProvider, (_, next) {
      final o = next.value;
      if (o == null) return;
      showDialog<void>(
        context: context,
        builder: (_) => IncomingOfferDialog(offer: o),
      );
    });
    ref.listen(pairRequestsProvider, (_, next) {
      final r = next.value;
      if (r == null) return;
      if (ref.read(moveProvider).phase == MovePhase.pairing) return; // the move screen shows this PIN
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PairRequestDialog(request: r),
      );
    });
    ref.listen(jamRequestsProvider, (_, next) {
      final r = next.value;
      if (r == null) return;
      showDialog<void>(
        context: context,
        builder: (_) => JamRequestDialog(request: r),
      );
    });
    // Permission and «È una cassa?» (Android; the stream is silent elsewhere).
    ref.listen(speakerPromptsProvider, (_, next) {
      final p = next.value;
      if (p != null) showSpeakerPrompt(context, p);
    });
    // The remote bridge's switch and the speaker's Jam live as long as the shell.
    ref.listen(jamBridgeProvider, (_, _) {}); // keep-alive only, no rebuild
    final speakerJam = ref.watch(speakerJamProvider);
    ref.listen(speakerOfferProvider, (_, next) {
      if (next.value == true) {
        showSpeakerOffer(context, speakerJam);
      } else {
        closeSpeakerOffer();
      }
    });
  }
}

class _WideShell extends ConsumerWidget {
  const _WideShell({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final panel = ref.watch(sidePanelProvider);
    final collapsed = width < 1000;
    // A vertical hinge must not cut the sidebar: the content starts after it.
    final hinge = MediaQuery.displayFeaturesOf(context)
        .where(
          (f) =>
              (f.type == DisplayFeatureType.hinge ||
                  f.type == DisplayFeatureType.fold) &&
              f.bounds.height >= MediaQuery.sizeOf(context).height * 0.9 &&
              f.bounds.width < width / 3,
        )
        .firstOrNull;
    final sidebarWidth = collapsed
        ? CcDims.sidebarCollapsedWidth
        : CcDims.sidebarWidth;
    final inset = hinge != null && hinge.bounds.left < sidebarWidth
        ? hinge.bounds.right
        : 0.0;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(left: inset),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    DesktopSidebar(collapsed: collapsed),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(child: body),
                          const EnrichResultListener(),
                          const ContinueArrivalListener(),
                          const ImportEventListener(),
                        ],
                      ),
                    ),
                    if (panel != SidePanel.none) SidePanelView(panel: panel),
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

class _UnfocusOnPush extends NavigatorObserver {
  _UnfocusOnPush(this.unfocus);

  final VoidCallback unfocus;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // The tab's root route is pushed while the navigator builds.
    if (previousRoute != null) unfocus();
  }
}
