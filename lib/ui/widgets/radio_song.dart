import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/fire_and_log.dart';
import '../../core/online/yt_types.dart';
import '../../core/text/format_utils.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/library_mark_providers.dart';
import '../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../providers/radio_song_providers.dart';
import '../../services/radio/icy_title.dart';
import '../screens/radio/radio_actions.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'library_mark.dart';
import 'library_mark_actions.dart';
import 'show_msg.dart';

/// What «Cerca questo brano» asks for.
String radioSongQuery(IcySong s) => s.artist.isEmpty ? s.title : '${s.artist} ${s.title}';

/// «+» of a song heard on a radio: saves it, then it is the library mark like any other. Nothing
/// without online music (lite).
class RadioSongMark extends ConsumerWidget {
  const RadioSongMark({super.key, required this.song});

  final IcySong song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(searchHasMusicProvider)) return const SizedBox.shrink();
    final l = context.l10n;
    final key = radioSongKey(song);
    // (tapped, subject): no subject while searching.
    final (tapped, subject) = ref.watch(radioSongSavesProvider.select((s) => (s.containsKey(key), s[key])));
    if (subject != null) return LibraryMark(subjects: [subject], look: MarkLook.button);
    if (tapped) {
      return SizedBox.square(
        dimension: CcDims.gap48,
        child: Center(
          child: SizedBox.square(
            dimension: CcDims.gap20,
            child: CircularProgressIndicator(strokeWidth: 2.5, semanticsLabel: l.markSaving),
          ),
        ),
      );
    }
    return IconButton(
      tooltip: l.addToLibrary,
      icon: const Icon(Icons.add_circle_outline_rounded),
      onPressed: () => fireAndLog(saveRadioSong(context, song), 'radio song save'),
    );
  }
}

/// Saves the song that was tapped, whatever the radio plays meanwhile: the first match at once
/// (with «Annulla»), a list to choose from when it is doubtful.
Future<void> saveRadioSong(BuildContext context, IcySong song) async {
  // Taken now: the row or the panel may be gone when the search ends.
  final container = ProviderScope.containerOf(context);
  final root = Navigator.of(context, rootNavigator: true);
  final found = await container.read(radioSongSavesProvider.notifier).search(song);
  if (found == null) return;
  final at = context.mounted ? context : root.context;
  if (!at.mounted) return;
  final l = at.l10n;
  switch (found) {
    case RadioAlready():
      showMsg(at, l.radioSongAlready);
    case RadioSure(:final result):
      await _save(at, container, song, result);
    case RadioChoose(:final results):
      final picked = await _pick(at, song, results);
      if (picked == null || !at.mounted) return;
      await _save(at, container, song, picked);
    case RadioFailed():
      showMsg(
        at,
        l.radioSearchFailed,
        action: SnackBarAction(
          label: l.retry,
          onPressed: () {
            if (at.mounted) fireAndLog(saveRadioSong(at, song), 'radio song save');
          },
        ),
      );
  }
}

/// The library mark's own save: same download or stream choice, same «Annulla».
Future<void> _save(BuildContext context, ProviderContainer container, IcySong song, YtResult result) {
  final subject = MarkSubject.online(result);
  final saves = container.read(radioSongSavesProvider.notifier);
  final key = radioSongKey(song);
  saves.remember(key, subject);
  // Taken back: the match may be the wrong one, the next «+» looks again.
  return saveToLibraryMark(context, [subject], onUndo: () => saves.forget(key));
}

/// The result chosen, or null. Its last row looks the song up in Search.
Future<YtResult?> _pick(BuildContext context, IcySong song, List<YtResult> results) => showCcSheet<YtResult>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) {
    final l = sheet.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        child: Consumer(
          builder: (inner, ref, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: Text(
                  results.isEmpty ? l.onlineNoneSure : l.radioPickTitle,
                  style: Theme.of(inner).textTheme.titleMedium,
                ),
                subtitle: Text(song.artist.isEmpty ? song.title : '${song.artist}, ${song.title}'),
              ),
              // At most three.
              for (final r in results)
                ListTile(
                  leading: const Icon(Icons.add_circle_outline_rounded),
                  title: Text(r.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    [
                      r.artists.isEmpty ? r.channel : r.artists.join(', '),
                      if (r.duration case final d?) formatDuration(d.inMilliseconds),
                    ].join(', '),
                  ),
                  onTap: () => Navigator.of(sheet).pop(r),
                ),
              ListTile(
                leading: const Icon(Icons.search_rounded),
                title: Text(l.radioSearchSong),
                onTap: () {
                  Navigator.of(sheet).pop();
                  searchOnAir(context, ref, radioSongQuery(song));
                },
              ),
            ],
          ),
        ),
      ),
    );
  },
);
