import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/sync/track_meta.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/lyrics_search_provider.dart';
import '../../../providers/karaoke_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show positionProvider;
import '../../../providers/romanization_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../services/lyrics/lyrics_shown.dart';
import '../../../services/lyrics/romanization_resolver.dart';
import '../../../core/text/lrc_parser.dart';
import '../../theme/tokens.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/karaoke_sheet.dart';
import 'lyrics_editor.dart';

/// Synchronised lyrics that scroll by themselves (variable-height rows, the
/// current one near the upper third), or the plain text, or the search states.
/// The body of the «Testo» panel and of the desktop side panel.
///
/// [LyricsView.shared] is somebody else's text (a Jam item): read only, on the
/// caller's clock, with no search or editor; translation and transliteration
/// only with a [translation] target.
class LyricsView extends ConsumerStatefulWidget {
  const LyricsView({super.key, required Track this.track}) : meta = null, position = null, onSeek = null, translation = null, romanizeAs = null;

  const LyricsView.shared({
    super.key,
    required TrackMeta this.meta,
    required ValueListenable<Duration> this.position,
    this.onSeek,
    this.translation,
    this.romanizeAs,
  }) : track = null;

  final Track? track;
  final TrackMeta? meta;
  final ValueListenable<Duration>? position;
  final TranslationTarget? translation;

  /// Transliteration of a shared text with no row here.
  final SharedRomanizationKey? romanizeAs;

  /// A tap on a line of the shared text; null: the lines are not tappable.
  final ValueChanged<Duration>? onSeek;

  @override
  ConsumerState<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends ConsumerState<LyricsView> {
  List<LrcLine> _lines = const [];
  List<GlobalKey> _keys = const [];
  String? _parsedFor;
  final _index = ValueNotifier<int>(-1);
  final _scroll = ScrollController();

  void _ensureParsed(String? synced) {
    if (synced == _parsedFor) return;
    _parsedFor = synced;
    _lines = synced == null ? const [] : parseLrc(synced);
    _keys = [for (var i = 0; i < _lines.length; i++) GlobalKey()];
    _index.value = -1;
    // Paused: no new event will come, so the held position sets the line.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow(widget.position != null ? widget.position!.value : ref.read(positionProvider).value);
    });
  }

  /// Only while the app is in the foreground.
  void _follow(Duration? pos) {
    final life = WidgetsBinding.instance.lifecycleState;
    if (pos != null && (life == null || life == AppLifecycleState.resumed)) _onPosition(pos);
  }

  void _onShared() => _follow(widget.position!.value);

  @override
  void initState() {
    super.initState();
    widget.position?.addListener(_onShared);
  }

  @override
  void didUpdateWidget(LyricsView old) {
    super.didUpdateWidget(old);
    if (old.position == widget.position) return;
    old.position?.removeListener(_onShared);
    widget.position?.addListener(_onShared);
  }

  @override
  void dispose() {
    widget.position?.removeListener(_onShared);
    _index.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onPosition(Duration pos) {
    if (_lines.isEmpty) return;
    final i = currentLrcIndex(_lines, pos);
    if (i == _index.value) return;
    _index.value = i;
    if (i < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || i >= _keys.length) return;
      _reveal(i, 0);
    });
    // From a post-frame callback, rows that keep their look schedule no frame.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Centres line [i]. A row not built yet is reached by a scroll to an offset
  /// estimated from the rows built so far, then tried again next frame.
  void _reveal(int i, int attempt) {
    final ctx = _keys[i].currentContext;
    if (ctx != null) {
      if (!ctx.mounted) return;
      final reduce = MediaQuery.disableAnimationsOf(context);
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.35,
        duration: reduce ? Duration.zero : CcMotion.sheet,
        curve: CcMotion.curveIn,
      );
      return;
    }
    if (attempt >= 3 || !_scroll.hasClients) return;
    final pos = _scroll.position;
    // The list's own extent estimate follows the average built row height.
    final total = pos.maxScrollExtent + pos.viewportDimension;
    // Aim half a viewport short so the row is inside the built range, not just past it.
    final target = (total * i / _lines.length - pos.viewportDimension / 2)
        .clamp(0.0, pos.maxScrollExtent);
    void retry() {
      if (mounted && i < _keys.length) _reveal(i, attempt + 1);
    }

    if (MediaQuery.disableAnimationsOf(context)) {
      pos.jumpTo(target);
      WidgetsBinding.instance.addPostFrameCallback((_) => retry());
    } else {
      // Try again once the scroll has landed, so the row is built by then.
      pos
          .animateTo(target, duration: CcMotion.sheet, curve: CcMotion.curveIn)
          .then((_) => retry());
    }
  }

  /// The row has a text: an old «failed» or «not found» must not come back
  /// if it is deleted again.
  void _dropStaleSearch() {
    final t = widget.track!;
    if (t.lyricsPlain == null && t.lyricsSynced == null) return;
    final search = lyricsSearchProvider(t.id);
    final s = ref.watch(search);
    if (s != LyricsSearch.failed && s != LyricsSearch.notFound) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(search.notifier).cancel();
    });
  }

  /// A plain line with its transliteration and translation below it.
  Widget _plainPair(int i, String line, String? rom, String? translation, TextStyle? big, TextStyle? small) {
    if (line.trim().isEmpty) return const SizedBox(height: CcDims.gap16);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
      // One announcement per group: the line, then what goes with it.
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(line, style: big, textAlign: TextAlign.center),
            if (rom != null) Text(rom, style: small?.copyWith(fontStyle: FontStyle.italic), textAlign: TextAlign.center),
            if (translation != null && translation != line)
              Text(translation, key: ValueKey('translated-plain-$i'), style: small, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final own = widget.track;
    final unsynced = own == null ? const <int>{} : ref.watch(unsyncedLyricsProvider);
    // Null for a shared text: whatever is per track of this library is skipped.
    final track = own == null ? null : lyricsAsShown(own, unsynced);
    final shared = widget.meta;
    if (track != null) {
      ref.listen(positionProvider, (_, next) => _follow(next.value));
      _dropStaleSearch();
    }
    final synced = track == null ? shared!.lyricsSynced : track.lyricsSynced;
    final plain = track == null ? shared!.lyricsPlain : track.lyricsPlain;
    _ensureParsed(synced);
    final target = track == null ? widget.translation : (id: track.id, jam: false, cacheId: track.id);
    final tr = target == null ? null : ref.watch(lyricsTranslationProvider);
    final translated = tr != null && tr.trackId == target!.id && tr.jam == target.jam ? tr : null;
    // Our own row keeps its typed and saved transliteration; a text without one is resolved in memory.
    final row = target?.cacheId;
    final other = widget.romanizeAs;
    final rom = row != null
        ? ref.watch(romanizationProvider(row)).value ?? RomanizationState.loading
        : other != null
        ? ref.watch(sharedRomanizationProvider(other)).value ?? RomanizationState.loading
        : RomanizationState.off;
    // Lines worked out for another text (the stream lags a frame) are not shown.
    final shownCount = _lines.isNotEmpty
        ? _lines.length
        : plainLines(plain ?? '').length;
    final romLines =
        rom.status == RomanizationStatus.ready && rom.lines.length == shownCount
        ? rom.lines
        : const <String?>[];
    final notice = switch (rom.status) {
      RomanizationStatus.unavailable => l.romanizationUnavailable,
      RomanizationStatus.downloading => l.romanizationDownloading,
      _ => null,
    };

    if (_lines.isNotEmpty) {
      final seek = track == null ? widget.onSeek : ref.read(playerControllerProvider).seek;
      final list = ListView.builder(
        controller: _scroll,
        // The rows pad themselves by 12: the text stays 18 dp from the edge.
        padding: const EdgeInsets.fromLTRB(CcDims.gap6, CcDims.gap24, CcDims.gap6, 200),
        itemCount: _lines.length,
        itemBuilder: (_, i) => _LyricRow(
          key: _keys[i],
          index: i,
          current: _index,
          onTap: seek == null ? null : () => seek(_lines[i].time),
          text: _lines[i].text.isEmpty ? '♪' : _lines[i].text,
          romanization: i < romLines.length ? romLines[i] : null,
          translation:
              translated != null &&
                  translated.synced &&
                  i < translated.lines.length &&
                  translated.lines[i] != _lines[i].text
              ? translated.lines[i]
              : null,
        ),
      );
      // Same structure with or without the notice: the list keeps its scroll.
      return Column(
        children: [
          notice == null
              ? const SizedBox.shrink()
              : _Notice(notice),
          if (track != null &&
              ref.watch(karaokePillPercentProvider) != null &&
              !ref.watch(karaokeBypassProvider))
            const _KaraokePill(),
          Expanded(child: list),
        ],
      );
    }
    if (plain != null) {
      final big = theme.titleLarge?.copyWith(fontWeight: FontWeight.w500);
      final lines = plainLines(plain);
      final below = translated != null && !translated.synced ? translated.lines : null;
      // Line by line when they match; a different split goes in one block under the text.
      final aligned = below != null && below.length == lines.length;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(CcDims.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Notice(l.lyricsNotSyncedNote, inset: false),
            if (notice != null) _Notice(notice, inset: false),
            const SizedBox(height: CcDims.gap8),
            if (romLines.isNotEmpty || aligned)
              // Lines with what goes below them, still selectable (F-126).
              SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, line) in lines.indexed)
                      _plainPair(
                        i,
                        line,
                        i < romLines.length ? romLines[i] : null,
                        aligned ? below[i] : null,
                        big,
                        theme.titleMedium?.copyWith(color: cc.textMuted),
                      ),
                  ],
                ),
              )
            else
              SelectableText(plain, style: big, textAlign: TextAlign.center),
            if (track != null && unsynced.contains(track.id) && own!.lyricsSynced != null) ...[
              const SizedBox(height: CcDims.gap16),
              Text(
                l.lyricsSyncedKept,
                textAlign: TextAlign.center,
                style: theme.bodySmall?.copyWith(color: cc.textMuted),
              ),
            ],
            if (below != null && !aligned) ...[
              const Divider(height: 32),
              SelectableText(
                below.join('\n'),
                key: const ValueKey('translated-plain'),
                textAlign: TextAlign.center,
                style: theme.titleMedium?.copyWith(color: cc.textMuted),
              ),
            ],
          ],
        ),
      );
    }
    if (track == null) return PanelState.empty(icon: Icons.lyrics_rounded, title: l.noLyrics);
    return _NoLyrics(track: track, onWrite: () => openLyricsEditor(context, own!));
  }
}

/// No text: nothing yet, searching, failed, not found or instrumental.
class _NoLyrics extends ConsumerWidget {
  const _NoLyrics({required this.track, required this.onWrite});

  final Track track;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(lyricsSearchProvider(track.id));
    final notifier = ref.read(lyricsSearchProvider(track.id).notifier);
    void search() => notifier.search(track);
    switch (state) {
      case LyricsSearch.searching:
        return PanelState.loading(
          title: l.lyricsSearching,
          message: l.lyricsSearchingHelp,
          actionLabel: l.cancel,
          onAction: notifier.cancel,
        );
      case LyricsSearch.failed:
        return PanelState.error(
          title: l.panelServiceDown,
          message: l.lyricsSearchFailedHelp,
          retryLabel: l.retry,
          onRetry: search,
        );
      case LyricsSearch.notFound:
        return PanelState.empty(
          icon: Icons.search_off_rounded,
          title: l.lyricsNotFound,
          actionLabel: l.searchAgain,
          actionIcon: Icons.refresh_rounded,
          actionOutlined: true,
          onAction: search,
          secondaryLabel: l.lyricsWrite,
          secondaryIcon: Icons.edit_rounded,
          onSecondary: onWrite,
        );
      case LyricsSearch.idle:
        // The flag only informs: «Cerca testo» and «Scrivi» stay open (D-700).
        final instrumental = ref.watch(instrumentalProvider(track)).value == true;
        return PanelState.empty(
          icon: instrumental ? Icons.music_note_rounded : Icons.lyrics_rounded,
          title: instrumental ? l.instrumentalTrack : l.lyricsEmptyTitle,
          message: instrumental ? l.instrumentalHelp : l.lyricsEmptyHelp,
          actionLabel: l.searchLyrics,
          actionIcon: Icons.search_rounded,
          secondaryIcon: Icons.edit_rounded,
          onAction: search,
          secondaryLabel: instrumental ? l.lyricsWriteAnyway : l.lyricsWrite,
          onSecondary: onWrite,
        );
    }
  }
}

/// One synced line, centred; the current one sits on a rounded box. Only the old and the
/// new current row repaint on a change; the colours fade instead of an Opacity layer.
class _LyricRow extends StatefulWidget {
  const _LyricRow({
    super.key,
    required this.index,
    required this.current,
    required this.onTap,
    required this.text,
    this.romanization,
    this.translation,
  });

  final int index;
  final ValueListenable<int> current;
  final VoidCallback? onTap;
  final String text;
  final String? romanization, translation;

  @override
  State<_LyricRow> createState() => _LyricRowState();
}

class _LyricRowState extends State<_LyricRow> {
  late bool _current = widget.current.value == widget.index;

  void _changed() {
    final current = widget.current.value == widget.index;
    if (current != _current) setState(() => _current = current);
  }

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_changed);
  }

  @override
  void dispose() {
    widget.current.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final radius = BorderRadius.circular(CcDims.rCard);
    TextStyle? weighted(TextStyle? s, int w) =>
        s?.copyWith(fontWeight: FontWeight.values[w ~/ 100 - 1], fontVariations: [FontVariation.weight(w.toDouble())]);
    final big = weighted(theme.titleLarge, _current ? 800 : 600);
    final small = weighted(theme.titleMedium, 500);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _current ? 1 : 0),
      duration: ccDuration(context, CcMotion.enter),
      builder: (_, t, _) {
        final color = Color.lerp(cc.textMuted, cc.text, t);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap2),
          child: Material(
            color: cc.surface2.withValues(alpha: t),
            borderRadius: radius,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: radius,
              // A one-line row reaches 48 dp without moving the text (D-877).
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
                child: Align(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap8),
                    child: _merge(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(widget.text, textAlign: TextAlign.center, style: big?.copyWith(color: color)),
                          if (widget.romanization != null)
                            Text(
                              widget.romanization!,
                              key: ValueKey('romanized-${widget.index}'),
                              textAlign: TextAlign.center,
                              style: small?.copyWith(color: color, fontStyle: FontStyle.italic),
                            ),
                          if (widget.translation != null)
                            Text(
                              widget.translation!,
                              key: ValueKey('translated-${widget.index}'),
                              textAlign: TextAlign.center,
                              style: small?.copyWith(color: Color.lerp(cc.textMuted, cc.accentSoft, t)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // One announcement for the original and its transliteration.
  Widget _merge(Widget child) =>
      widget.romanization == null ? child : MergeSemantics(child: child);
}

/// «Senza sincronia», «Traslitterazione non disponibile», «Scarico il dizionario cinese…».
class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.inset = true});

  final String text;

  /// False where the scroll view already pads the sides.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: EdgeInsets.fromLTRB(inset ? CcDims.margin : 0, CcDims.gap8, inset ? CcDims.margin : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap10),
        // The page colour: a filled box on the sheet's surface.
        decoration: BoxDecoration(color: cc.bg, borderRadius: BorderRadius.circular(CcDims.rCard)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 20, color: cc.textMuted),
            const SizedBox(width: CcDims.gap8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: cc.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Voce 20 %»: reopens the karaoke slider from the lyrics.
class _KaraokePill extends ConsumerWidget {
  const _KaraokePill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final percent = ref.watch(karaokePillPercentProvider) ?? 0;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          CcDims.gap8,
          CcDims.margin,
          0,
        ),
        child: ActionChip(
          avatar: Icon(Icons.mic_rounded, size: 18, color: cc.accent),
          label: Text(context.l10n.karaokePill(percent)),
          onPressed: () => showKaraokeSheet(context),
        ),
      ),
    );
  }
}
