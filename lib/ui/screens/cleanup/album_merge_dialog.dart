import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../data/repositories/library_queries.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/track_ops.dart';
import '../../../providers/library_providers.dart';
import '../../../services/tags/tag_writer.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/tag_write_ui.dart';
import '../../theme/tokens.dart';
import '../../widgets/search_input_decoration.dart';

/// «Unisci con…» on an album: pick the albums to fold into [main], name the
/// result (title and artist), and every track goes to that one album with the
/// cover of [main]. Resolves to true when it merged. The edit lives only in
/// the library (files are never touched) and the snackbar can undo it.
Future<bool> showAlbumMergeDialog(
  BuildContext context,
  WidgetRef ref,
  AlbumSummary main,
) async {
  final done = await showDialog<_Picked>(
    context: context,
    builder: (_) => _AlbumMergeDialog(main: main),
  );
  if (done == null || !context.mounted) return false;
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final editor = ref.read(trackEditorProvider);
  final tracks = await ref.read(trackOpsProvider).ofAlbums([
    main.albumKey,
    ...done.keys,
  ]);
  final before = await editor.saveMany(
    tracks,
    album: done.title,
    albumArtist: done.artist,
    cover: main.coverKey == null
        ? null
        : (hasCover: tracks.any((t) => t.coverKey == main.coverKey && t.hasCover), coverKey: main.coverKey), // a thumbnail stays one
  );
  final outcome = await editor.writeToFiles(
    tracks,
    (_) => TagChanges(album: done.title, albumArtist: done.artist),
  );
  showTagFileOutcome(messenger, l, outcome);
  if (context.mounted) {
    showUndoSnack(
      context,
      l.albumMerged(done.keys.length + 1, done.title),
      () => editor.restoreMany(before),
    );
  }
  return true;
}

/// Window height left (at text scale 1) under which the merge dialog's buttons join the scroll view.
const _crampedHeight = 240.0;

class _Picked {
  const _Picked(this.keys, this.title, this.artist);

  final List<String> keys;
  final String title, artist;
}

class _AlbumMergeDialog extends ConsumerStatefulWidget {
  const _AlbumMergeDialog({required this.main});

  final AlbumSummary main;

  @override
  ConsumerState<_AlbumMergeDialog> createState() => _AlbumMergeDialogState();
}

class _AlbumMergeDialogState extends ConsumerState<_AlbumMergeDialog> {
  late final _title = TextEditingController(text: widget.main.title ?? '');
  late final _artist = TextEditingController(text: widget.main.artist ?? '');
  final _search = TextEditingController();
  final _picked = <String>{};
  String _query = '';
  List<AlbumSummary>? _albums;
  List<(AlbumSummary, String)> _index = const [];

  /// The albums that can be folded in, with their search text built once per list.
  List<AlbumSummary> _others(List<AlbumSummary> all) {
    if (!identical(all, _albums)) {
      _albums = all;
      _index = [
        for (final a in all)
          if (a.albumKey != widget.main.albumKey && a.title != null)
            (a, normalize('${a.title} ${a.artist ?? ''}')),
      ];
    }
    final q = normalize(_query);
    return [
      for (final (a, text) in _index)
        if (q.isEmpty || text.contains(q)) a,
    ];
  }

  Widget _albumTile(AppLocalizations l, AlbumSummary a) => CheckboxListTile(
    key: ValueKey('merge-${a.albumKey}'),
    dense: true,
    value: _picked.contains(a.albumKey),
    onChanged: (v) => setState(() {
      v == true ? _picked.add(a.albumKey) : _picked.remove(a.albumKey);
    }),
    secondary: CoverImage(coverKey: a.coverKey, size: CcDims.rowCover),
    title: Text(a.title ?? l.unknownAlbum, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      a.variousArtists ? l.variousArtists : (a.artist ?? l.unknownArtist),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
  );

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _ok =>
      _picked.isNotEmpty &&
      _title.text.trim().isNotEmpty &&
      _artist.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final others = _others(ref.watch(albumsProvider).value ?? const []);
    final name = widget.main.title ?? l.unknownAlbum;
    // Little room left (large text, keyboard open): the buttons scroll too, or the field has none.
    final media = MediaQuery.of(context);
    final cramped = media.size.height - media.viewInsets.bottom < media.textScaler.scale(_crampedHeight);
    final actions = [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(l.cancel),
      ),
      FilledButton(
        key: const ValueKey('merge-go'),
        onPressed: _ok
            ? () => Navigator.pop(
                context,
                _Picked(_picked.toList(), _title.text.trim(), _artist.text.trim()),
              )
            : null,
        child: Text(l.albumMergeAction),
      ),
    ];
    return AlertDialog(
      // The title scrolls with the fields: with large text and the keyboard open it would take their room.
      insetPadding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap8),
      contentPadding: const EdgeInsets.fromLTRB(CcDims.gap24, CcDims.gap12, CcDims.gap24, CcDims.gap12),
      content: SizedBox(
        width: 460,
        // One scroll view: the fields go away with the list, nothing is squeezed by the keyboard.
        child: CustomScrollView(
          shrinkWrap: true,
          slivers: [
            SliverList.list(
              children: [
                Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(l.albumMergeTitle, style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(height: CcDims.gap8),
                Text(l.albumMergeIntro(name)),
                const SizedBox(height: CcDims.gap12),
                TextField(
                  key: const ValueKey('merge-title'),
                  controller: _title,
                  decoration: InputDecoration(labelText: l.albumFieldTitle),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: CcDims.gap12),
                TextField(
                  key: const ValueKey('merge-artist'),
                  controller: _artist,
                  decoration: InputDecoration(labelText: l.albumFieldArtist),
                  onChanged: (_) => setState(() {}),
                ),
                const AlsoInFileTile(),
                const SizedBox(height: CcDims.gap8),
                TextField(
                  key: const ValueKey('merge-search'),
                  controller: _search,
                  decoration: searchInputDecoration(context, hint: l.albumMergeSearch),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
            if (others.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(icon: Icons.album_rounded, message: l.albumMergeNone),
              )
            else
              SliverList.builder(
                itemCount: others.length,
                itemBuilder: (_, i) => _albumTile(l, others[i]),
              ),
            if (cramped)
              SliverToBoxAdapter(
                child: OverflowBar(alignment: MainAxisAlignment.end, spacing: CcDims.gap8, children: actions),
              ),
          ],
        ),
      ),
      actions: cramped ? null : actions,
    );
  }
}
