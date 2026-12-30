import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/app_log.dart';
import '../../../core/online/yt_types.dart' show YtResult;
import '../../../core/text/format_utils.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/repositories/track_trim.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/daylist_save_provider.dart';
import '../../../providers/genre_list_providers.dart' show genreRulesProvider;
import '../../../providers/library_mark_providers.dart' show MarkSubject;
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart' show settingsProvider;
import '../../../services/daylist/daylist_models.dart' show kDaylistMinTracks;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart' show trackRowExtentOf;
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/async_body.dart' show RowsLoading;
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_sheet.dart' show CcAction, showCcActionSheet;
import '../../widgets/collection_header.dart';
import '../../widgets/collection_meta.dart';
import '../../widgets/dislike_sheet.dart' show showDislikeSheetFor;
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/online_queue_row.dart' show SuggestedMarker;
import '../../widgets/page_frame.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/prompt_name.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/show_msg.dart' show showMsgOn;
import '../../widgets/track_row.dart' show LiveTrackRow, trackRowWide;
import '../../widgets/track_row_selection.dart';
import '../../widgets/track_table.dart';
import '../online/online_song_row.dart' show OnlineSongRow, queueOnline;
import '../playlists/playlist_detail_screen.dart';
import '../settings/settings_screen.dart';
import 'daylist_labels.dart';

const _selectionKey = 'daylist';

void _openSettings(BuildContext context) => ShellNav.open<void>(
  context,
  Scaffold(
    appBar: CcAppBar(compactTitle: true, title: context.l10n.settingsPageDaylist),
    body: const SettingsPageView(SettingsPage.daylist),
  ),
);

Widget _settingsButton(BuildContext context) => IconButton(
  tooltip: context.l10n.daylistSettingsOpen,
  icon: const Icon(Icons.settings_outlined),
  onPressed: () => _openSettings(context),
);

/// The daylist of the current slot: the collection header, when it changes next
/// and the songs (suggested ones marked as elsewhere); else why there is none.
class DaylistScreen extends ConsumerStatefulWidget {
  const DaylistScreen({super.key});

  @override
  ConsumerState<DaylistScreen> createState() => _DaylistScreenState();
}

class _DaylistScreenState extends ConsumerState<DaylistScreen> {
  /// The error «Riprova» was tapped on: while it is still loading, the skeleton shows.
  /// An automatic retry brings another error, so it never flickers.
  Object? _retried;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(daylistProvider);
    final d = ref.watch(daylistVisibleProvider);
    // A failed reload keeps the page on screen: it is logged all the same.
    ref.listen(daylistProvider, (prev, next) {
      if (next.hasValue && next.hasError && next.error != prev?.error) {
        AppLog.w('daylist: reload failed', next.error, next.stackTrace);
      }
    });
    if (d != null && !d.result.tooFew && d.result.items.isNotEmpty) {
      // The menu runs on this context and ref: the page may be gone when an entry is tapped.
      return _DaylistPage(d, onMenu: () => _menu(context, ref, d));
    }
    final Widget body;
    if (d != null) {
      body = _empty(context, l.daylistFewTitle(daylistSlotName(l, d.slotIndex)), l.daylistFewHelp(kDaylistMinTracks));
    } else if (async.hasError && !(async.isLoading && identical(async.error, _retried))) {
      body = LoadError(
        async.error!,
        async.stackTrace!,
        onRetry: () {
          setState(() => _retried = async.error);
          ref.invalidate(daylistProvider);
        },
        secondaryLabel: l.daylistSettingsOpen,
        onSecondary: () => _openSettings(context),
      );
    } else if (async.isLoading) {
      body = const RowsLoading();
    } else {
      final slot = ref.watch(daylistConfigProvider).slotAt(ref.read(daylistClockProvider)());
      body = _empty(context, l.daylistSlotOffTitle(daylistSlotName(l, slot)), l.daylistSlotOffHelp);
    }
    return Scaffold(
      appBar: CcAppBar(contentWidth: PageFrame.maxWidth, title: l.daylistTitle, actions: [_settingsButton(context)]),
      body: PageFrame(
        child: ListView(padding: EdgeInsets.zero.withDock(context), children: [body]),
      ),
    );
  }

  Widget _empty(BuildContext context, String message, String help) => EmptyState(
    icon: Icons.schedule_rounded,
    message: message,
    help: help,
    actionLabel: context.l10n.daylistSettingsOpen,
    onAction: () => _openSettings(context),
  );

  Future<void> _menu(BuildContext context, WidgetRef ref, DaylistState d) =>
      showCcActionSheet<String>(
        context: context,
        groups: [
          [
            CcAction<String>(
              icon: Icons.refresh_rounded,
              label: context.l10n.daylistRegenerate,
              value: 'daylist-regenerate',
              onTap: () => _regenerate(ref),
            ),
            CcAction<String>(
              icon: Icons.playlist_add_rounded,
              label: context.l10n.daylistSaveAsPlaylist,
              value: 'daylist-save',
              onTap: () => _save(context, ref, d),
            ),
          ],
        ],
      );

  Future<void> _regenerate(WidgetRef ref) async {
    final actions = ref.read(daylistActionsProvider);
    try {
      await actions.regenerate();
    } catch (e, st) {
      AppLog.e('daylist regenerate failed', e, st);
    }
  }

  /// Saves [d], the daylist as it was when the menu opened, even if the slot changes under the dialog.
  Future<void> _save(BuildContext context, WidgetRef ref, DaylistState d) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final date = DateFormat.MMMd(Localizations.localeOf(context).toString())
        .format(ref.read(daylistClockProvider)());
    final save = ref.read(daylistSaveProvider);
    final name = await promptName(
      context,
      title: l.daylistSaveAsPlaylist,
      confirmLabel: l.save,
      initial: '${daylistName(l, d.slotIndex, const [])}, $date',
      note: l.daylistSaveNote(d.result.items.length),
    );
    if (name == null) return;
    final playlist = await save.save(d, name);
    if (playlist == null) {
      showMsgOn(messenger, l.daylistSaveFailed);
      return;
    }
    showMsgOn(
      messenger,
      l.daylistSaved(playlist.name),
      persist: true,
      action: SnackBarAction(
        label: l.daylistSavedOpen,
        onPressed: () => nav.push(
          MaterialPageRoute<void>(builder: (_) => PlaylistDetailScreen(playlist: playlist)),
        ),
      ),
    );
  }
}

class _DaylistPage extends ConsumerWidget {
  const _DaylistPage(this.d, {required this.onMenu});

  final DaylistState d;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final r = d.result;
    final rules = ref.watch(genreRulesProvider).value ?? const {};
    final actions = ref.read(daylistActionsProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final picking = ref.watch(selectionProvider(_selectionKey).select((s) => s.active));
    final own = <Track>[for (final i in r.items) ?i.track];
    final selection = RowSelection(listKey: _selectionKey, visibleIds: [for (final t in own) t.id]);
    final suggested = r.items.length - own.length;
    // Unknown lengths add nothing.
    final durationMs = r.items.fold<int>(
      0,
      (a, i) => a + (i.track != null ? playedDurationMs(i.track!) : i.suggestion!.result.duration?.inMilliseconds ?? 0),
    );
    final extra = [
      // R-418: the filters the daylist on screen was made with.
      ?daylistFiltersText(l, d.slot.filters),
      if (suggested > 0) l.daylistSuggestedCount(suggested),
      // D-473: fewer than 50 songs says so under the title.
      if (r.isShort) l.daylistShortNote(r.items.length),
    ].join('\n');
    final coverKeys = playlistCoverKeys(null, [for (final t in own) t.coverKey]);
    final extent = trackRowExtentOf(context, compact);

    return SelectionScope(
      listKey: _selectionKey,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(listKey: _selectionKey, tracks: own),
        title: l.daylistTitle,
        pinnedTitle: true,
        name: daylistName(l, d.slotIndex, r.genres, rules),
        cover: (s) => PlaylistCover(size: s, coverKeys: coverKeys, radius: CcDims.rGrid),
        meta: collectionMeta(l, tracks: r.items.length, durationMs: durationMs),
        extra: extra.isEmpty ? null : extra,
        onPlay: () => actions.play(),
        shuffleIds: [for (final t in own) t.id],
        shuffleKey: daylistListKey,
        shufflePlus: false,
        scrollerCount: r.items.length,
        menu: IconButton(
          key: const ValueKey('daylist-more'),
          tooltip: CatalogAction.more.label(l),
          icon: Icon(CatalogAction.more.icon),
          onPressed: onMenu,
        ),
        barActions: [_settingsButton(context)],
        slivers: [
          SliverToBoxAdapter(child: _NextChange(d.slotIndex)),
          TrackTableHeaderSliver(compact: compact),
          SliverList.builder(
            itemCount: r.items.length,
            itemBuilder: (_, i) {
              final item = r.items[i];
              final track = item.track;
              void play() => actions.play(startIndex: i);
              if (track == null) {
                return _SuggestedRow(item.suggestion!.result, number: i + 1, picking: picking, onPlay: play);
              }
              return SizedBox(
                height: extent,
                child: LayoutBuilder(
                  builder: (context, box) => LiveTrackRow(
                    track: track,
                    compact: compact,
                    selection: selection,
                    index: i + 1,
                    artistColumn: true,
                    // The wide table has a column for the length; a narrow row says it after the artist.
                    subtitleSuffix: trackRowWide(context, box.maxWidth) ? null : formatDuration(playedDurationMs(track)),
                    keepSuffix: true,
                    onTap: play,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// «Si aggiorna alle…»: the next slot switched on, never one that is off.
class _NextChange extends ConsumerWidget {
  const _NextChange(this.slotIndex);

  final int slotIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final config = ref.watch(daylistConfigProvider);
    final next = config.nextEnabled(slotIndex);
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
      child: Row(
        mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Icon(Icons.schedule_rounded, size: 20, color: cc.accentSoft),
          const SizedBox(width: CcDims.gap8),
          Flexible(
            child: Text(
              l.daylistUpdates(daylistSlotName(l, next), daylistHour(config.slots[next].startHour)),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// A suggested song: the online row with «Suggerito»; inert while own songs are picked.
class _SuggestedRow extends ConsumerWidget {
  const _SuggestedRow(this.result, {required this.number, required this.picking, required this.onPlay});

  final YtResult result;
  final int number;
  final bool picking;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void menu() => showDislikeSheetFor(context, ref, result);
    return IgnorePointer(
      ignoring: picking,
      child: OnlineSongRow(
        result: result,
        mark: MarkSubject.online(result),
        number: number,
        inAlbum: false,
        inTable: true,
        tagLine: const SuggestedMarker(),
        onTap: picking ? null : onPlay,
        onLongPress: picking ? null : menu,
        onMore: picking ? null : menu,
        onQueue: picking ? null : () => queueOnline(context, ref, result),
      ),
    );
  }
}
