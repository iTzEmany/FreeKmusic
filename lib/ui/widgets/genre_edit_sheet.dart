import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/genres/genre_table.dart';
import '../../data/db/app_database.dart' show GenreRule, Track;
import '../../data/repositories/genre_pick_repository.dart';
import '../../l10n/genre_names.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/genre_list_providers.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'prompt_name.dart';
import 'show_msg.dart';

/// «Genere» of a song or of a selection: genre and style chosen by hand, or back to the automatic choice.
/// True when something was written.
Future<bool> showGenreSheet(BuildContext context, List<Track> tracks) async {
  if (tracks.isEmpty || !context.mounted) return false;
  final ops = ProviderScope.containerOf(context, listen: false).read(genreOpsProvider);
  TrackGenrePick? current;
  try {
    if (tracks.length == 1) current = await ops.pickOf(tracks.single.id);
  } on Object catch (e, st) {
    AppLog.w('genre of a song not read', e, st);
  }
  if (!context.mounted) return false;
  return await showCcSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _GenreSheet(tracks: tracks, current: current),
      ) ??
      false;
}

class _GenreSheet extends ConsumerStatefulWidget {
  const _GenreSheet({required this.tracks, required this.current});

  final List<Track> tracks;
  final TrackGenrePick? current;

  @override
  ConsumerState<_GenreSheet> createState() => _GenreSheetState();
}

class _GenreSheetState extends ConsumerState<_GenreSheet> {
  late String? _genre = widget.current?.genre;
  late String? _style = widget.current?.style;
  bool _busy = false;

  Future<void> _write(Future<void> Function(GenreOps ops, List<int> ids) write) async {
    if (_busy) return;
    _busy = true;
    final failed = context.l10n.loadFailed;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var done = false;
    try {
      await write(ref.read(genreOpsProvider), [for (final t in widget.tracks) t.id]);
      done = true;
    } on Object catch (e, st) {
      AppLog.w('genre chosen by hand not written', e, st);
      showMsgOn(messenger, failed);
    }
    if (mounted) navigator.pop(done);
  }

  /// A name the table knows as a style of this genre is that style, not a second one like it.
  Future<void> _newStyle(String genre) async {
    final l = context.l10n;
    final name = await promptName(context, title: l.genreStyleNew, confirmLabel: l.save);
    if (name == null || !mounted) return;
    final known = lookupGenre(name).where((r) => r.genre == genre && r.style != null).firstOrNull?.style ??
        genreIdsNamed(name).where((id) => id.startsWith('$genre.')).firstOrNull;
    setState(() => _style = known ?? customStyleId(genre, name));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final list = ref.watch(genreListProvider).value ?? const <GenreCount>[];
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    String name(String id) => genreLabelOf(l, id, rules[id]?.name);
    bool merged(String id) => rules[id]?.mergedInto != null;
    final genre = _genre;
    // The library's genres first, biggest first, then the rest of the table.
    final genres = {for (final g in list) ?g.id, ...kBigGenres.keys}.where((id) => !merged(id));
    final present = [
      for (final g in list)
        if (g.id == genre)
          for (final s in g.styles) s.id,
    ];
    final styles = {
      ...present.isNotEmpty ? present : kStyles.keys.where((s) => genreOfStyle(s) == genre),
      ?_style,
    }.where((id) => !merged(id));
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap4),
      child: Text(text, style: theme.titleSmall?.copyWith(color: context.cc.accentSoft)),
    );
    Widget chips(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Wrap(spacing: CcDims.gap8, children: children),
    );
    Widget chip(String key, String text, bool selected, VoidCallback onTap) => ChoiceChip(
      key: ValueKey(key),
      label: Text(text),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
    final note = widget.tracks.length == 1
        ? [?widget.tracks.single.artist, l.genreSheetNote].join('. ')
        : l.genreSheetNote;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.margin, CcDims.gap4),
                  child: Text(
                    widget.tracks.length == 1
                        ? l.genreSheetTitle(widget.tracks.single.title)
                        : l.genreSheetMany(widget.tracks.length),
                    style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
                child: Text(note, style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
              ),
              label(l.fieldGenre),
              chips([
                for (final id in genres)
                  chip('pick-genre-$id', name(id), id == genre, () {
                    if (id == genre) return;
                    setState(() {
                      _genre = id;
                      _style = null;
                    });
                  }),
              ]),
              if (genre != null) ...[
                label(l.genreSheetStyle(name(genre))),
                chips([
                  for (final id in styles) chip('pick-style-$id', name(id), id == _style, () => setState(() => _style = id)),
                  chip('pick-style-none', l.genreStyleNone, _style == null, () => setState(() => _style = null)),
                  ActionChip(
                    key: const ValueKey('pick-style-new'),
                    avatar: const Icon(Icons.add_rounded),
                    label: Text(l.genreStyleNew),
                    onPressed: () => _newStyle(genre),
                  ),
                ]),
              ],
              Padding(
                padding: const EdgeInsets.all(CcDims.gap16),
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: CcDims.gap8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    TextButton(
                      key: const ValueKey('pick-auto'),
                      onPressed: () => _write((ops, ids) => ops.clearManual(ids)),
                      child: Text(l.genreAuto),
                    ),
                    FilledButton(
                      onPressed: genre == null
                          ? null
                          : () {
                              // Saved as it was: nothing to write.
                              final now = widget.current;
                              if (now?.genre == genre && now?.style == _style) {
                                Navigator.of(context).pop(false);
                              } else {
                                _write((ops, ids) => ops.setManual(ids, genre, _style));
                              }
                            },
                      child: Text(l.save),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
