import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/genre_list_providers.dart' show genreRulesProvider;
import '../../../services/daylist/daylist_builder.dart' show DaylistItem;
import '../../../data/db/app_database.dart' show Track;
import '../../../core/online/yt_types.dart' show YtResult;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart' show ccIconDensity;
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/dislike_sheet.dart' show showDislikeSheetFor;
import '../../widgets/net_thumbnail.dart';
import '../../widgets/online_queue_row.dart' show SuggestedMarker;
import '../../widgets/play_buttons.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/shuffle_button.dart' show ShufflePill;
import '../../../providers/player_providers.dart' show playerControllerProvider;
import '../../widgets/show_msg.dart' show showMsgOn, showQueued;
import '../../widgets/track_actions.dart' show showTrackActions;
import '../online/online_song_row.dart' show queueOnline;
import '../../theme/app_theme.dart' show trackRowExtentOf;
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart' show LiveTrackRow, SwipeToQueue, trackRowWide;
import '../../widgets/track_row_selection.dart';
import '../../widgets/track_table.dart';
import '../../widgets/page_frame.dart';
import '../../../providers/settings_providers.dart' show settingsProvider;
import '../settings/settings_screen.dart';
import 'daylist_labels.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cc_sheet.dart' show CcAction, showCcActionSheet;
import '../../widgets/prompt_name.dart';
import '../playlists/playlist_detail_screen.dart';
import '../../../providers/daylist_save_provider.dart';
import 'package:intl/intl.dart' show DateFormat;

/// The daylist of the current slot: title, genres, Play and Shuffle, when it
/// changes next, and the songs (suggested ones marked as elsewhere).
const _selectionKey = 'daylist';

class DaylistScreen extends ConsumerWidget {
  const DaylistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final d = ref.watch(daylistVisibleProvider);
    final rules = ref.watch(genreRulesProvider).value ?? const {};
    final actions = ref.read(daylistActionsProvider);
    // A wide window lists the own songs as the table does (Ctrl / Shift + click pick them);
    // the order is the daylist's own, so the headers do not sort.
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final own = <Track>[
      for (final i in d?.result.items ?? const <DaylistItem>[]) ?i.track,
    ];
    final selection = RowSelection(
      listKey: _selectionKey,
      visibleIds: [for (final t in own) t.id],
    );
    return SelectionScope(
      listKey: _selectionKey,
      visibleIds: selection.visibleIds,
      child: Scaffold(
      appBar: SelectableAppBar(
        listKey: _selectionKey,
        tracks: own,
        normal: CcAppBar(
        title: l.daylistTitle,
        actions: _actions(context, ref, d),
        ),
      ),
      body: PageFrame(child: d == null || d.result.tooFew
          ? Center(
              child: Text(
                l.daylistEmpty,
                style: text.bodyLarge?.copyWith(color: cc.textMuted),
              ),
            )
          : LayoutBuilder(builder: (context, box) {
              final wide = trackRowWide(context, box.maxWidth);
              return ListView(
              padding: const EdgeInsets.only(bottom: CcDims.gap24)
                  .withDock(context),
              children: [
                _header(context, d, daylistName(l, d.slotIndex, d.result.genres, rules)),
                if (d.result.genres.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      CcDims.margin,
                      CcDims.gap12,
                      CcDims.margin,
                      0,
                    ),
                    child: Semantics(
                      label: l.daylistGenres,
                      child: Wrap(
                        spacing: CcDims.gap6,
                        runSpacing: CcDims.gap6,
                        children: [
                          for (final g in {for (final g in d.result.genres) daylistGenreLabel(l, g, rules)})
                            Chip(
                              label: Text(g),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    CcDims.margin,
                    CcDims.gap12,
                    CcDims.margin,
                    0,
                  ),
                  child: Wrap(
                    spacing: CcDims.gap8,
                    runSpacing: CcDims.gap8,
                    children: [
                      PlayPill(onPressed: () => actions.play()),
                      const ShufflePill(listKey: daylistListKey, plus: false),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    CcDims.margin,
                    CcDims.gap12,
                    CcDims.margin,
                    CcDims.gap8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 20,
                        color: cc.accentSoft,
                      ),
                      const SizedBox(width: CcDims.gap8),
                      Expanded(
                        child: Text(
                          l.daylistUpdates(
                            daylistSlotName(l, (d.slotIndex + 1) % 8),
                            daylistHour(d.nextChange.hour),
                          ),
                          style: text.bodySmall?.copyWith(color: cc.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                if (wide) TrackTableHeader(compact: compact),
                for (final (i, item) in d.result.items.indexed)
                  item.track == null
                      ? _SuggestedRow(
                          item.suggestion!.result,
                          () => actions.play(startIndex: i),
                        )
                      : wide
                      ? SizedBox(
                          height: trackRowExtentOf(context, compact),
                          child: LiveTrackRow(
                            track: item.track!,
                            compact: compact,
                            selection: selection,
                            index: i + 1,
                            artistColumn: true,
                            onTap: () => actions.play(startIndex: i),
                          ),
                        )
                      : _OwnRow(item.track!, () => actions.play(startIndex: i)),
              ],
            );
            })),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, WidgetRef ref, DaylistState? d) {
    final l = context.l10n;
    return [
      if (d != null && !d.result.tooFew)
        IconButton(
          key: const ValueKey('daylist-more'),
          tooltip: CatalogAction.more.label(l),
          icon: Icon(CatalogAction.more.icon),
          onPressed: () => _menu(context, ref, d),
        ),
      IconButton(
        tooltip: l.daylistSettingsOpen,
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => ShellNav.open<void>(
          context,
          Scaffold(
            appBar: CcAppBar(compactTitle: true, title: l.settingsPageDaylist),
            body: const SettingsPageView(SettingsPage.daylist),
          ),
        ),
      ),
    ];
  }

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

  Widget _header(BuildContext context, DaylistState d, String name) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final r = d.result;
    final sug = r.items.where((i) => i.suggestion != null).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlaylistCover(
            size: 112,
            radius: CcDims.rCard,
            coverKeys: playlistCoverKeys(null, [
              for (final i in r.items) i.track?.coverKey,
            ]),
          ),
          const SizedBox(width: CcDims.gap16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: text.titleLarge,
                ),
                const SizedBox(height: CcDims.gap6),
                Text(
                  l.tracksCount(r.items.length),
                  style: text.bodySmall?.copyWith(color: cc.textMuted),
                ),
                if (sug > 0)
                  Text(
                    l.daylistSuggestedCount(sug),
                    style: text.bodySmall?.copyWith(color: cc.textMuted),
                  ),
                // D-473: fewer than 50 songs says so under the title.
                if (r.isShort)
                  Text(
                    l.daylistShortNote(r.items.length),
                    style: text.bodySmall?.copyWith(color: cc.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnRow extends ConsumerWidget {
  const _OwnRow(this.track, this.onPlay);

  final Track track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _row(
    context,
    CoverImage(coverKey: track.coverKey, size: 48),
    track.title,
    Text(
      track.artist ?? context.l10n.unknownArtist,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    onPlay,
    () => showTrackActions(context, track),
    () async {
      final added = await ref
          .read(playerControllerProvider)
          .addToQueue(track.id);
      if (context.mounted) showQueued(context, added);
    },
    'own-${track.id}',
  );
}

class _SuggestedRow extends ConsumerWidget {
  const _SuggestedRow(this.result, this.onPlay);

  final YtResult result;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artist = result.artists.join(', ');
    return _row(
      context,
      NetThumbnail(
        url: result.thumbnailUrl,
        width: 48,
        height: 48,
        icon: Icons.music_note_rounded,
      ),
      result.title,
      // One label: a separate ', ' would be read as its own item.
      Semantics(
        label: artist.isEmpty
            ? context.l10n.suggestedBadge
            : '${context.l10n.suggestedBadge}, $artist',
        excludeSemantics: true,
        child: Row(
          children: [
            const SuggestedMarker(),
            if (artist.isNotEmpty) ...[
              const Text(', '),
              Flexible(
                child: Text(
                  artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
      onPlay,
      () => showDislikeSheetFor(context, ref, result),
      () => queueOnline(context, ref, result),
      'sug-${result.indexKey}',
    );
  }
}

Widget _row(
  BuildContext context,
  Widget cover,
  String title,
  Widget sub,
  VoidCallback onTap,
  VoidCallback onMore,
  VoidCallback onQueue,
  String swipeKey,
) {
  final text = Theme.of(context).textTheme;
  final cc = context.cc;
  return SwipeToQueue(
    swipeKey: 'swipe-daylist-$swipeKey',
    onQueue: onQueue,
    child: Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: onTap,
                onLongPress: onMore,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: CcDims.margin,
                    top: CcDims.gap6,
                    bottom: CcDims.gap6,
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(CcDims.rList),
                        child: cover,
                      ),
                      const SizedBox(width: CcDims.gap12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyLarge,
                            ),
                            DefaultTextStyle.merge(
                              style: text.bodySmall?.copyWith(
                                color: cc.textMuted,
                              ),
                              child: sub,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: CatalogAction.more.label(context.l10n),
          visualDensity: ccIconDensity,
          onPressed: onMore,
          icon: Icon(CatalogAction.more.icon, color: cc.textMuted),
        ),
        const SizedBox(width: CcDims.gap8),
      ],
    ),
  );
}
