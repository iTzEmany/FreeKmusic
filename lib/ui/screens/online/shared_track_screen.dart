import '../../../core/fire_and_log.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../core/share/share_fragment.dart' show SharedFragment, SharedRow, untitledShare;
import '../../../core/text/format_utils.dart' show formatDuration;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/external_share_provider.dart' show externalShareProvider;
import '../../../providers/issue_providers.dart' show linkOpenerProvider;
import '../../../providers/online_collection_providers.dart' show SharedRef;
import '../../../providers/shared_lookup_providers.dart';
import '../../../providers/library_add_providers.dart' show libraryAdderProvider;
import '../../../providers/library_mark_providers.dart';
import '../../../core/online/yt_types.dart' show YtResult, smallVideoThumbnail;
import '../../../services/online/catalog/external_collection.dart';
import '../../shell/shazam_share.dart' show openSearchWith;
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/library_mark_actions.dart';
import '../../widgets/show_msg.dart';
import '../now_playing/now_playing_screen.dart' show playFromSearchAndOpen, playFromSearchNotice;
import 'online_song_row.dart' show queueOnline;
import 'shared_page_parts.dart';

/// The page of one track shared by link (mockup section c): title, artist and length come from the link, the cover
/// from YouTube Music when the network is there. Nothing plays by itself; «Salva» keeps the track in the library as a
/// streamed row (no file) and only on this tap.
class SharedTrackScreen extends ConsumerStatefulWidget {
  const SharedTrackScreen(this.fragment, {super.key});

  final SharedFragment fragment;

  @override
  ConsumerState<SharedTrackScreen> createState() => _SharedTrackScreenState();
}

class _SharedTrackScreenState extends ConsumerState<SharedTrackScreen> {
  bool _busy = false;

  late final _src = SharedRef(widget.fragment);
  SharedRow get _row => widget.fragment.rows.first;
  SharedLookupNotifier get _lookup => ref.read(sharedLookupProvider(_src).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _lookup.want(0);
    });
  }

  /// Runs [job] with the found track; a second tap while one runs does nothing.
  Future<void> _withTrack(Future<void> Function(TrackReady m) job) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      final m = await _lookup.resolve(0);
      if (!mounted) return;
      if (m is TrackReady) await job(m);
    } on Object catch (e, st) {
      AppLog.w('shared track: action failed', e, st);
      if (mounted) showMsg(context, context.l10n.loadFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play() => _withTrack((m) async {
    switch (m) {
      case TrackReadyOnline(:final result):
        await playFromSearchAndOpen(context, ref, result);
      case TrackReadyLibrary(:final track):
        await playFromSearchNotice(context, ref, track: track);
    }
  });

  Future<void> _queue() => _withTrack((m) async {
    if (m is TrackReadyOnline) await queueOnline(context, ref, m.result);
  });

  /// What the «+»/check of the track stands on, once the lookup found it.
  MarkSubject? _subject(TrackMatch m) => switch (m) {
    TrackReadyOnline(:final result) => _onlineSubject(result),
    TrackReadyLibrary(:final track) => MarkSubject.of(track),
    _ => null,
  };

  /// «Salva» keeps the track without a file, in either storage mode.
  MarkSubject _onlineSubject(YtResult r) {
    final adder = ref.read(libraryAdderProvider);
    return MarkSubject.online(r, add: () async => await adder.saveStreamNow(r) == null ? null : true);
  }

  Future<void> _toggleSaved(bool saved) => _withTrack((m) async {
    final s = _subject(m);
    if (s == null) return;
    saved ? await removeFromLibraryMark(context, [s]) : await saveToLibraryMark(context, [s]);
  });

  void _searchMore() {
    final a = _row.artist ?? '';
    final found = ref.read(sharedLookupProvider(_src)).matches.first;
    final name = a.isNotEmpty ? a : (found is TrackReadyOnline ? found.result.channel : '');
    if (name.isNotEmpty) openSearchWith(context, ref, name);
  }

  Future<void> _share() async {
    final link = sharedLinkOf(widget.fragment);
    try {
      await ref.read(externalShareProvider).shareText(link);
    } on Object catch (e, st) {
      AppLog.w('shared track: share failed, copying', e, st);
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) showMsg(context, context.l10n.copied);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: sharedLinkOf(widget.fragment)));
    if (mounted) showMsg(context, context.l10n.copied);
  }

  /// Only an id that passed the decoder goes in the address; a row without one opens a search on YouTube Music.
  String get _ytmUrl {
    final id = _row.id;
    if (id != null) return 'https://music.youtube.com/watch?v=$id';
    return 'https://music.youtube.com/search?q=${Uri.encodeQueryComponent('${_row.artist ?? ''} ${_row.title ?? ''}'.trim())}';
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final lookup = ref.watch(sharedLookupProvider(_src));
    final m = lookup.matches.first;
    // «Salvato»: the track is in the library (read from the row while the lookup runs).
    final subject = _subject(m);
    final state = subject == null ? null : ref.watch(markSourcesProvider.select((m) => markStateOf(m, subject)));
    final saved = state == null
        ? _row.id != null && (ref.watch(sharedTrackSavedProvider(_row.id!)).value ?? false)
        : state == MarkState.saved || state == MarkState.downloaded || state == MarkState.userFile;
    final lite = !ref.watch(sharedYoutubeProvider);
    final off = lookup.offline;
    final gone = m is TrackNotFound;
    final failed = lookup.failed.contains(0);
    final found = switch (m) {
      TrackReadyOnline(:final result) => (
        title: result.title,
        artist: result.artists.isNotEmpty ? result.artists.join(', ') : result.channel,
        ms: result.duration?.inMilliseconds,
        cover: result.thumbnailUrl,
      ),
      TrackReadyLibrary(:final track) => (title: track.title, artist: track.artist ?? '', ms: track.durationMs, cover: null),
      _ => null,
    };
    // The link's own words first, then the link's title (unless it is the «no name» one), then what was found.
    final linkTitle = (_row.title ?? '').isNotEmpty
        ? _row.title!
        : (widget.fragment.title != untitledShare ? widget.fragment.title : (found?.title ?? ''));
    final title = linkTitle.isNotEmpty ? linkTitle : l.sharedUntitledRow;
    final artist = (_row.artist ?? '').isNotEmpty ? _row.artist! : (found?.artist ?? '');
    final ms = _row.seconds != null ? _row.seconds! * 1000 : found?.ms;
    // The lookup has not decided yet: no buttons or actions of the found page (they would flash before «gone»). A saved
    // track already knows its answer.
    final pending = m is TrackPending && !off && !lite && !failed && !saved;
    final noCover = off || lite || gone;
    // The cover is known from the video id at once; the one found by the lookup replaces it.
    final coverUrl = noCover ? null : (found?.cover ?? (_row.id == null ? null : smallVideoThumbnail(_row.id!)));
    return SharedPageScaffold(
      title: l.sharedTrackBar,
      coverUrl: coverUrl,
      actions: [
        IconButton(
          tooltip: l.moreActions,
          onPressed: () => fireAndLog(
            showCcActionSheet<String>(
              context: context,
              title: title,
              groups: [
                [CcAction<String>(icon: Icons.link_rounded, label: l.copyLink, value: 'shared-menu-copy', onTap: _copy)],
              ],
            ),
            'shared menu',
          ),
          icon: const Icon(Icons.more_vert_rounded),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          // Mockup `.tpage`: 4 / 8 dp padding on top of the page margin, 6 dp between the blocks.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
            child: Column(
              children: [
                const SizedBox(height: CcDims.gap10),
                _cover(context, coverUrl, l.fieldCover, noCover),
                const SizedBox(height: CcDims.gap16),
                Semantics(
                  header: true,
                  child: Text(title, textAlign: TextAlign.center, style: sharedText(context, 24, 800, color: cc.text, height: 1.15, spacing: -0.36)),
                ),
                if (artist.isNotEmpty) ...[
                  const SizedBox(height: CcDims.gap6),
                  Text(artist, textAlign: TextAlign.center, style: sharedText(context, 16, 600, color: cc.textMuted, height: 1.4)),
                ],
                const SizedBox(height: CcDims.gap10),
                Wrap(
                  spacing: CcDims.gap8,
                  runSpacing: CcDims.gap8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (ms != null) _chip(context, formatDuration(ms), mono: true),
                    _chip(context, 'YouTube Music'),
                    if (saved) _chip(context, l.sharedInLibrary, accent: true),
                  ],
                ),
                const SizedBox(height: CcDims.gap16),
                if (pending)
                  // Mockup `.spin`: 28 dp ring, 3 dp, in the accent.
                  Semantics(
                    liveRegion: true,
                    label: l.playerLoading,
                    child: SizedBox(height: CcDims.gap48, child: Center(child: SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3, color: cc.accent, backgroundColor: sharedLine(context))))),
                  )
                else ...[
                  SharedCtaRow(center: true, children: _buttons(l, lite, off, gone, saved, state == MarkState.userFile || state == MarkState.saving, artist, linkTitle)),
                  _note(l, lite, off, gone, failed, saved, artist, linkTitle),
                  if (!lite && !gone) ..._actions(l, artist),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 196 dp, radius 16, with its shadow; a tile of the flat grey with a note when there is no picture to show.
  Widget _cover(BuildContext context, String? url, String label, bool flat) {
    final cc = context.cc;
    return Semantics(
      image: true,
      label: label,
      child: flat
          ? SizedBox.square(
              dimension: 196,
              child: DecoratedBox(
                decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rSheet)),
                child: Icon(Icons.music_note_rounded, size: 56, color: cc.npSecondary),
              ),
            )
          : Container(
              decoration: BoxDecoration(boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))]),
              child: NetThumbnail(url: url, width: 196, height: 196, radius: CcDims.rSheet, icon: Icons.music_note_rounded),
            ),
    );
  }

  Widget _chip(BuildContext context, String t, {bool mono = false, bool accent = false}) {
    final cc = context.cc;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent ? cc.accent.withValues(alpha: 0.2) : cc.surface2,
        borderRadius: BorderRadius.circular(11),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 22), // grows with the text size
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
          child: Center(
            widthFactor: 1,
            child: Text(
              t,
              style: sharedText(context, 11.5, 700, color: accent ? (cc.isLight ? cc.accentText : cc.accentSoft) : cc.textMuted, tabular: mono),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buttons(AppLocalizations l, bool lite, bool off, bool gone, bool saved, bool locked, String artist, String title) {
    if (lite) {
      return [
        SharedPill(label: l.copyLink, filled: true, onPressed: () => fireAndLog(_copy(), 'shared copy link')),
        SharedPill(label: l.sharedFullVersion, onPressed: () => fireAndLog(ref.read(linkOpenerProvider).open(kReleasePageUrl), 'shared open release page')),
      ];
    }
    if (gone) {
      final q = [title, artist].where((s) => s.isNotEmpty).join(' '); // never the «Brano di YouTube Music» stand-in
      return [
        SharedPill(
          label: l.sharedFindCatalog,
          icon: Icons.search_rounded,
          filled: true,
          onPressed: q.isEmpty ? null : () => openSearchWith(context, ref, q),
        ),
      ];
    }
    final why = off ? l.shareImportOffline : null;
    return [
      SharedPill(label: l.play, icon: Icons.play_arrow_rounded, filled: true, whyOff: why, onPressed: off ? null : () => fireAndLog(_play(), 'shared play')),
      SharedPill(
        label: saved ? l.sharedSavedBtn : l.save,
        icon: saved ? Icons.check_circle_outline_rounded : Icons.add_circle_outline_rounded,
        pressed: saved,
        whyOff: why,
        onPressed: off || locked
            ? null
            : () => fireAndLog(_toggleSaved(saved), 'shared save'),
      ),
    ];
  }

  /// Mockup: 6 dp gap + 4 dp margin above the note, 6 + 6 below it (a column does not collapse margins).
  static const _noteMargin = EdgeInsets.only(top: CcDims.gap10, bottom: CcDims.gap6);

  Widget _note(AppLocalizations l, bool lite, bool off, bool gone, bool failed, bool saved, String artist, String title) {
    if (off) {
      return SharedNote(
        icon: Icons.wifi_off_rounded,
        title: l.sharedOfflineTitle,
        body: l.sharedOfflineTrackBody,
        warn: true,
        live: true,
        margin: _noteMargin,
        action: l.retry,
        onAction: () => _lookup
          ..retry()
          ..want(0),
      );
    }
    if (lite) return SharedNote(icon: Icons.info_outline_rounded, title: l.sharedLiteTitle, body: l.shareImportNeedsYoutube, margin: _noteMargin);
    if (gone) {
      final q = [title, artist].where((s) => s.isNotEmpty).join(' ');
      return SharedNote(
        icon: Icons.info_outline_rounded,
        title: l.sharedTrackGoneTitle,
        body: q.isEmpty ? null : l.sharedTrackGoneBody(q),
        margin: _noteMargin,
      );
    }
    if (failed) {
      return SharedNote(
        icon: Icons.info_outline_rounded,
        title: l.sharedCheckTitle,
        body: l.sharedCheckBody,
        live: true,
        margin: _noteMargin,
        action: l.retry,
        onAction: () => _lookup
          ..retry()
          ..want(0),
      );
    }
    if (saved) return SharedNote(icon: Icons.check_rounded, title: l.sharedSavedNoteTitle, body: l.sharedSavedNoteBody, live: true, margin: _noteMargin);
    return const SizedBox.shrink();
  }

  List<Widget> _actions(AppLocalizations l, String artist) {
    final cc = context.cc;
    // 1 dp line above every row but the first (mockup `.lst`).
    Widget row(IconData icon, String label, VoidCallback onTap, {String key = '', bool first = false}) => InkWell(
      key: ValueKey('shared-track-$key'),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: sharedLine(context)))),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap6),
            child: Row(
              children: [
                Icon(icon, color: cc.npSecondary),
                const SizedBox(width: CcDims.gap14),
                Expanded(child: Text(label, style: sharedText(context, 14, 600, color: cc.text, height: 1.4))),
              ],
            ),
          ),
        ),
      ),
    );
    return [
      const SizedBox(height: CcDims.gap12),
      row(Icons.queue_music_rounded, l.addToQueue, () => fireAndLog(_queue(), 'shared queue'), key: 'queue', first: true),
      if (artist.isNotEmpty) row(Icons.person_outline_rounded, l.sharedMoreOf(artist), _searchMore, key: 'artist'),
      row(Icons.ios_share_rounded, l.shareAction, () => fireAndLog(_share(), 'shared share'), key: 'share'),
      row(Icons.open_in_new_rounded, l.sharedOpenYtm, () => fireAndLog(ref.read(linkOpenerProvider).open(_ytmUrl), 'shared open ytm'), key: 'open'),
    ];
  }
}
