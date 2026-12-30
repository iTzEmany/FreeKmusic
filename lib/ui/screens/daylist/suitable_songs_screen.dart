import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/genre_names.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_count_providers.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/player_providers.dart' show playerControllerProvider;
import '../../../providers/settings_providers.dart' show settingsProvider;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart' show rowExtentOf, trackRowExtent;
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/track_row.dart';
import 'daylist_labels.dart';

/// The one way to the list of suitable songs of the slot at [slot].
void openSuitableSongs(BuildContext context, int slot) => ShellNav.open<void>(context, SuitableSongsScreen(slot));

/// The suitable songs of a slot (R-414): the house rows with the genre after the artist, the song's data under each.
class SuitableSongsScreen extends ConsumerWidget {
  const SuitableSongsScreen(this.slot, {super.key});

  final int slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final config = ref.watch(daylistConfigProvider).slots[slot];
    final count = ref.watch(daylistCountProvider(config)).value?.count;
    final rows = ref.watch(daylistSuitableRowsProvider(config));
    // A re-read (a play, a heart, a measure) keeps the list and its scroll position.
    final shown = rows.value;
    final note = [
      daylistSlotName(l, slot),
      if (count != null)
        for (final f in config.filters.active)
          if (!config.filters.includeUnknown.contains(f) && count.missing[f]! > 0)
            l.daylistMissing(count.missing[f]!, l.daylistDatum(f.name)),
    ];
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: CcDims.listWidth,
        compactTitle: true,
        titleWidget: count == null
            ? Text(daylistSlotName(l, slot))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${count.suitable} ${l.daylistSuitable(count.suitable)}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    daylistDotted(note),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: cc.textMuted),
                  ),
                ],
              ),
      ),
      body: PageFrame.list(
        child: AsyncBody<DaylistSuitableRows?>(
          value: shown == null ? rows : AsyncData(shown),
          onRetry: () => ref.invalidate(daylistCountLibraryProvider),
          data: (list) {
            if (list == null) return const RowsLoading();
            if (list.isEmpty) {
              return SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.filter_alt_off_rounded,
                  message: l.daylistNoSuitable,
                  help: l.daylistNoSuitableHelp,
                ),
              );
            }
            return _SongList(list);
          },
        ),
      ),
    );
  }
}

class _SongList extends ConsumerWidget {
  const _SongList(this.rows);

  final DaylistSuitableRows rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final style = Theme.of(context).textTheme.bodySmall!.copyWith(color: context.cc.textMuted);
    // The dense height: the data sits close under the row's own two lines.
    final rowExtent = rowExtentOf(context, trackRowExtent(true));
    // With large text a kept suffix would come before the artist.
    final keepGenre = MediaQuery.textScalerOf(context).scale(10) < 13;
    return LayoutBuilder(
      builder: (context, box) {
        final wide = trackRowWide(context, box.maxWidth);
        // Where the title of the row starts: the data lines up with it.
        final cover = compact ? 40.0 : CcDims.gap48;
        final start = CcDims.margin + CcDims.gap12 + (wide ? trackNumberWidth(context, wide: true) + cover : CcDims.gap48);
        final lines = wide ? 1 : 2;
        final line = (MediaQuery.textScalerOf(context).scale(style.fontSize!) * (style.height ?? 1.5)).ceilToDouble();
        return ListView.builder(
          padding: EdgeInsets.zero.withDock(context),
          itemCount: rows.length,
          itemExtent: rowExtent + lines * line + CcDims.gap8,
          itemBuilder: (_, i) {
            final (:track, :song) = rows[i];
            final pick = song.pick;
            void play() => ref.read(playerControllerProvider).playFromList([for (final r in rows) r.track], i);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: rowExtent,
                  child: LiveTrackRow(
                    track: track,
                    compact: compact,
                    // No hairline between a row and its own data (the only other effect: bars on the playing cover).
                    equalizer: true,
                    subtitleSuffix: pick != null
                        ? genreLabelOf(l, pick.genre, pick.genreName)
                        : song.tags.isEmpty
                        ? null
                        : genreDisplay(song.tags.first),
                    keepSuffix: keepGenre,
                    onTap: play,
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: play,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(start: start, end: CcDims.margin),
                    child: Text(
                      daylistSongData(l, song.sound),
                      key: ValueKey('daylist-song-data-${song.id}'),
                      maxLines: lines,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
