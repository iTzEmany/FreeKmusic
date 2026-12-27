import '../../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../../core/fire_and_log.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../core/share/share_fragment.dart' show SharedKind, SharedRow;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/issue_providers.dart' show linkOpenerProvider;
import '../../../providers/online_collection_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/shared_lookup_providers.dart';
import '../../../services/online/catalog/external_collection.dart';
import '../../shell/shazam_share.dart' show shortTitle;
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/show_msg.dart';
import 'shared_page_parts.dart';
import 'shared_playlist_rows.dart';
import '../../shell/shazam_share.dart' show openSearchWith;

/// The page of a list shared by link (mockup section c): the list is there at once, from the link; each row is
/// linked to YouTube Music while it is shown (`sharedLookupProvider`). Play and Casuale start with the first row
/// found; the mode of «Casuale» (the same control and play path as the other collection pages) is applied by Play; nothing is saved until «Salva» is tapped (D-702, D-524).
///
/// [play] (`playMixedAndOpen`) and [shuffle] (the shuffle pill) come from the caller: importing them here would put
/// this page in the import cycle of the player screens.
class SharedPlaylistView extends ConsumerStatefulWidget {
  const SharedPlaylistView(this.source, {required this.play, required this.shuffle, this.file, super.key});

  final SharedRef source;
  final Future<void> Function(BuildContext, WidgetRef, List<MixItem>, {required PlayContext playContext, int? index, Object? listKey}) play;
  final Widget Function(Object listKey) shuffle;

  /// A received .m3u8 (245.5): the same page with «Importa» instead of «Salva».
  final SharedFileInfo? file;

  @override
  ConsumerState<SharedPlaylistView> createState() => _SharedPlaylistViewState();
}

class _SharedPlaylistViewState extends ConsumerState<SharedPlaylistView> {
  final _shown = <int>{};
  Set<int>? _queued; // rows a Play already sent to the queue
  bool _playing = false, _saving = false, _saved = false;

  SharedRef get _src => widget.source;
  SharedFileInfo? get _file => widget.file;
  String get _listKey => 'online-collection:shared:${_src.hashCode}';
  SharedLookupNotifier get _lookup => ref.read(sharedLookupProvider(_src).notifier);

  PlayContext get _context => PlayContext(
    _src.fragment.kind == SharedKind.album ? PlayContextKind.album : PlayContextKind.playlist,
    _src.fragment.title,
  );

  MixItem _mix(TrackMatch m) => switch (m) {
    TrackReadyOnline(:final result) => (track: null, online: result, seedTitle: null),
    TrackReadyLibrary(:final track) => (track: track, online: null, seedTitle: null),
    _ => throw StateError('only ready rows are played'),
  };

  /// Plays from [row], or from the first row that is found (resolving them in order); without [row] the list's own
  /// «Casuale» mode applies, as on the other collection pages. A second tap while one runs does nothing.
  Future<void> _play({int? row}) async {
    if (_playing || !mounted) return;
    setState(() => _playing = true);
    final n = _lookup;
    final total = _src.fragment.rows.length;
    try {
      var start = row ?? 0;
      TrackMatch m = const TrackPending();
      for (var k = 0; k < total; k++) {
        m = await n.resolve(start);
        if (!mounted) return;
        if (m is TrackReady || row != null || ref.read(sharedLookupProvider(_src)).offline) break;
        start = (start + 1) % total;
      }
      if (m is! TrackReady) return;
      final matches = ref.read(sharedLookupProvider(_src)).matches;
      final ready = [for (var i = 0; i < matches.length; i++) if (matches[i] is TrackReady) i];
      _queued = ready.toSet();
      fireAndLog(
        widget.play(
          context,
          ref,
          [for (final i in ready) _mix(matches[i])],
          playContext: _context,
          listKey: _listKey,
          index: row == null ? null : ready.indexOf(start), // a tapped row keeps the player's shuffle
        ),
        'shared play',
      );
      n.wantAll([for (var i = 0; i < total; i++) i]); // the rest joins the queue as it is found
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  /// Rows found after Play go to the end of the queue while it still comes from this page (D-525).
  void _extendQueue(List<TrackMatch> matches) {
    final queued = _queued;
    final ctrl = ref.read(playerControllerProvider);
    if (queued == null || !ctrl.isPlayingList(_listKey)) return;
    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      if (m is! TrackReady || !queued.add(i)) continue;
      fireAndLog(switch (m) {
        TrackReadyOnline(:final result) => ctrl.appendOnline(result),
        TrackReadyLibrary(:final track) => ctrl.appendTrack(track.id),
      }, 'shared queue extend');
    }
  }

  /// «Salva»: only here, and only on this tap. Looks up every row, then saves the ones found as a playlist.
  Future<void> _save() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_saved) return;
    if (_saving) return showMsgOn(messenger, l.shareImportBusy);
    setState(() => _saving = true);
    final n = _lookup;
    final f = _src.fragment;
    try {
      showMsgOn(messenger, l.shareImportSearching(f.rows.length));
      await n.resolveAll();
      if (!mounted) return;
      final lookup = ref.read(sharedLookupProvider(_src));
      if (lookup.offline) return showMsgOn(messenger, l.shareImportNetwork);
      // A row that could not be checked is not a missing one: a playlist saved now would pass for the whole list.
      if (lookup.failed.isNotEmpty) return showMsgOn(messenger, l.sharedCheckTitle);
      final saved = await saveToLibrary(ref, f.title, lookup.matches, fallback: l.newPlaylist, metas: _file?.metas);
      if (saved == null) return showMsgOn(messenger, l.extSaveNothing);
      final found = lookup.matches.whereType<TrackReady>().length;
      final file = _file;
      final total = file?.totalRows ?? f.rows.length;
      if (!mounted) {
        // The page was closed during the import: the playlist is saved, only `ref` and the action are gone.
        return showMsgOn(
          messenger,
          found == total ? l.sharedFileImportedAll(found) : l.sharedFileImportedPartial(found, total),
        );
      }
      if (file != null) {
        final row = await playlistRowOf(ref, saved.id);
        showMsgOn(
          messenger,
          found == total ? l.sharedFileImportedAll(found) : l.sharedFileImportedPartial(found, total),
          persist: true,
          action: row == null
              ? null
              : SnackBarAction(label: l.sharedFileOpen, onPressed: () {
                  if (mounted) file.openPlaylist(context, ref, row);
                }),
        );
      } else {
        showMsgOn(
          messenger,
          found == f.rows.length
              ? l.extSavedAs(shortTitle(saved.name))
              : l.extSavedPartial(shortTitle(saved.name), found, f.rows.length),
        );
      }
      if (mounted) setState(() => _saved = true);
    } on Object catch (e, st) {
      AppLog.w(_file == null ? 'shared page: playlist not saved' : 'shared file: playlist not imported', e, st);
      showMsgOn(messenger, l.loadFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: sharedLinkOf(_src.fragment)));
    if (mounted) showMsg(context, context.l10n.copied);
  }

  void _retry() {
    _lookup
      ..retry()
      ..wantAll(_shown);
  }

  void _openMenu() {
    final l = context.l10n;
    fireAndLog(
      showCcActionSheet<String>(
        context: context,
        title: _src.fragment.title,
        groups: [
          [CcAction<String>(icon: Icons.link_rounded, label: l.copyLink, value: 'shared-menu-copy', onTap: _copyLink)],
        ],
      ),
      'shared menu',
    );
  }

  void _searchByHand(SharedRow r) {
    final words = [r.title ?? '', r.artist ?? ''].where((s) => s.isNotEmpty).join(' ');
    if (words.isEmpty) return;
    openSearchWith(context, ref, words);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = _src.fragment;
    final lookup = ref.watch(sharedLookupProvider(_src));
    ref.listen(sharedLookupProvider(_src), (_, next) => _extendQueue(next.matches));
    final lite = !ref.watch(sharedYoutubeProvider);
    final off = lookup.offline;
    final wide = sharedWide(context);
    final covers = [for (final m in lookup.matches) if (m is TrackReadyOnline && m.result.thumbnailUrl != null) m.result.thumbnailUrl!];
    return SharedPageScaffold(
      title: _file == null ? l.sharedPlaylistBar : l.sharedFileBar,
      coverUrl: off || lite || covers.isEmpty ? null : covers.first,
      actions: [IconButton(tooltip: l.moreActions, onPressed: _openMenu, icon: const Icon(Icons.more_vert_rounded))],
      slivers: [
        if (_file case final file?) SliverToBoxAdapter(child: SharedFileChip(name: file.fileName, from: file.from)),
        SliverToBoxAdapter(
          child: SharedPlaylistHeader(fragment: f, matches: lookup.matches, linked: !off && !lite, viaLink: _file == null, actions: wide ? _buttons(l, lite, off) : null),
        ),
        if (!wide) SliverToBoxAdapter(child: _buttons(l, lite, off)),
        SliverToBoxAdapter(child: _note(l, lookup, lite)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: CcDims.gap10, bottom: CcDims.gap2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l.tracks, style: sharedText(context, 13, 700, color: context.cc.npSecondary, height: 1.4)),
                Text('${f.rows.length}', style: sharedText(context, 13, 700, color: context.cc.npSecondary, height: 1.4, tabular: true)),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: f.rows.length,
          itemBuilder: (_, i) => SharedPlaylistRow(
            key: ValueKey('shared-row-$i'),
            row: f.rows[i],
            match: lookup.matches[i],
            waiting: !off && !lite,
            failed: lookup.failed.contains(i),
            onRetry: _retry,
            onShown: () {
              if (_shown.add(i)) setState(() {}); // the «linking» note counts the rows shown
              _lookup.want(i);
            },
            onTap: lite || off ? null : () => fireAndLog(_play(row: i), 'shared row play'),
            onFind: ref.watch(searchHasMusicProvider) ? () => _searchByHand(f.rows[i]) : null,
            libraryTag: _file != null,
          ),
        ),
      ],
    );
  }

  Widget _buttons(AppLocalizations l, bool lite, bool off) {
    final Widget row;
    if (lite) {
      row = SharedCtaRow(
        children: [
          SharedPill(label: l.copyLink, filled: true, onPressed: () => fireAndLog(_copyLink(), 'shared copy link')),
          SharedPill(
            label: l.sharedFullVersion,
            onPressed: () => fireAndLog(ref.read(linkOpenerProvider).open(kReleasePageUrl), 'shared open release page'),
          ),
        ],
      );
    } else {
      final why = off ? l.shareImportOffline : null;
      final file = _file != null;
      final play = SharedPill(
        label: l.play,
        icon: Icons.play_arrow_rounded,
        filled: !file || _saved,
        whyOff: why,
        onPressed: off ? null : () => fireAndLog(_play(), 'shared play'),
      );
      // The same control as the other collection pages: it sets the mode of the next Play, it plays nothing itself.
      final shuffle = off
          ? SharedPill(label: l.shuffle, icon: Icons.shuffle_rounded, iconOnly: true, whyOff: why, onPressed: null)
          : widget.shuffle(_listKey);
      final save = SharedPill(
        label: _saved ? (file ? l.sharedImportedBtn : l.sharedSavedBtn) : (file ? l.sharedImport : l.save),
        icon: _saved ? Icons.check_circle_outline_rounded : (file ? Icons.download_rounded : Icons.add_circle_outline_rounded),
        filled: file && !_saved,
        pressed: _saved,
        whyOff: why,
        onPressed: off ? null : () => fireAndLog(_save(), 'shared save'),
      );
      row = SharedCtaRow(children: file && !_saved ? [save, play] : [play, shuffle, save]);
    }
    return Padding(padding: const EdgeInsets.only(top: CcDims.gap6), child: row);
  }

  Widget _note(AppLocalizations l, SharedLookup lookup, bool lite) {
    final total = lookup.matches.length;
    if (lookup.offline) {
      return SharedNote(
        icon: Icons.wifi_off_rounded,
        title: l.sharedOfflineTitle,
        body: l.sharedOfflineListBody,
        warn: true,
        live: true,
        action: l.retry,
        onAction: _retry,
      );
    }
    if (lite) {
      return SharedNote(icon: Icons.info_outline_rounded, title: l.sharedLiteTitle, body: l.sharedLiteListBody);
    }
    final pending = _shown.any((i) => lookup.matches[i] is TrackPending && !lookup.failed.contains(i));
    if (pending) {
      return SharedNote(
        icon: Icons.sync_rounded,
        title: l.sharedLinkingTitle,
        body: l.sharedLinkingBody(lookup.settled, total),
        live: true,
      );
    }
    if (lookup.failed.isNotEmpty) {
      return SharedNote(
        icon: Icons.info_outline_rounded,
        title: l.sharedCheckTitle,
        body: l.sharedCheckBody,
        live: true,
        action: l.retry,
        onAction: _retry,
      );
    }
    final file = _file;
    if (file != null && _saved) {
      final found = lookup.matches.whereType<TrackReady>().length;
      final missing = total - found;
      final body = [
        if (missing > 0) l.sharedImportedMissing(missing),
        if (file.lyricsCount > 0) l.sharedFileNoteLyrics(file.lyricsCount),
      ].join(' ');
      return SharedNote(icon: Icons.info_outline_rounded, title: l.sharedImportedTitle(found, total), body: body.isEmpty ? null : body);
    }
    if (lookup.notFound > 0) {
      return SharedNote(
        icon: Icons.info_outline_rounded,
        title: l.sharedNotFoundTitle(lookup.notFound),
        body: l.sharedNotFoundBody,
      );
    }
    if (file != null) {
      final inLib = lookup.matches.whereType<TrackReadyLibrary>().length;
      final body = [
        if (inLib > 0) l.sharedFileNoteLibrary(inLib),
        if (file.lyricsCount > 0) l.sharedFileNoteLyrics(file.lyricsCount),
      ].join(' ');
      return SharedNote(icon: Icons.info_outline_rounded, title: l.sharedFileNoteTitle(total), body: body.isEmpty ? null : body);
    }
    return const SizedBox.shrink();
  }
}
