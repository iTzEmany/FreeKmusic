import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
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
class LyricsView extends ConsumerStatefulWidget {
  const LyricsView({super.key, required this.track});

  final Track track;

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
      if (mounted) _follow(ref.read(positionProvider).value);
    });
  }

  /// Only while the app is in the foreground.
  void _follow(Duration? pos) {
    final life = WidgetsBinding.instance.lifecycleState;
    if (pos != null && (life == null || life == AppLifecycleState.resumed)) _onPosition(pos);
  }

  @override
  void dispose() {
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
    final t = widget.track;
    if (t.lyricsPlain == null && t.lyricsSynced == null) return;
    final search = lyricsSearchProvider(t.id);
    final s = ref.watch(search);
    if (s != LyricsSearch.failed && s != LyricsSearch.notFound) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(search.notifier).cancel();
    });
  }

  Widget _plainPair(
    String line,
    String? rom,
    TextStyle? big,
    TextStyle? small,
  ) {
    if (line.trim().isEmpty) return const SizedBox(height: CcDims.gap16);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
      // One announcement per pair: the line, then its transliteration.
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line, style: big),
            if (rom != null) Text(rom, style: small),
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
    final unsynced = ref.watch(unsyncedLyricsProvider);
    final track = lyricsAsShown(widget.track, unsynced);
    ref.listen(positionProvider, (_, next) => _follow(next.value));
    _ensureParsed(track.lyricsSynced);
    _dropStaleSearch();
    final tr = ref.watch(lyricsTranslationProvider);
    final translated = tr != null && tr.trackId == track.id ? tr : null;
    final rom =
        ref.watch(romanizationProvider(track.id)).value ??
        RomanizationState.loading;
    // Lines worked out for another text (the stream lags a frame) are not shown.
    final shownCount = _lines.isNotEmpty
        ? _lines.length
        : plainLines(track.lyricsPlain ?? '').length;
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
      final ctrl = ref.read(playerControllerProvider);
      final list = ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          CcDims.gap24,
          CcDims.margin,
          200,
        ),
        itemCount: _lines.length,
        itemBuilder: (_, i) => _LyricRow(
          key: _keys[i],
          index: i,
          current: _index,
          onTap: () => ctrl.seek(_lines[i].time),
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
          if (ref.watch(karaokePillPercentProvider) != null &&
              !ref.watch(karaokeBypassProvider))
            const _KaraokePill(),
          Expanded(child: list),
        ],
      );
    }
    final plain = track.lyricsPlain;
    if (plain != null) {
      final big = theme.titleLarge?.copyWith(fontWeight: FontWeight.w500);
      return SingleChildScrollView(
        padding: const EdgeInsets.all(CcDims.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Notice(l.lyricsNotSyncedNote),
            if (notice != null) _Notice(notice),
            if (romLines.isNotEmpty)
              // Pairs of line and transliteration, still selectable (F-126).
              SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, line) in plainLines(plain).indexed)
                      _plainPair(
                        line,
                        i < romLines.length ? romLines[i] : null,
                        big,
                        theme.titleMedium?.copyWith(color: cc.textMuted),
                      ),
                  ],
                ),
              )
            else
              SelectableText(plain, style: big),
            if (unsynced.contains(track.id) &&
                widget.track.lyricsSynced != null) ...[
              const SizedBox(height: CcDims.gap16),
              Text(
                l.lyricsSyncedKept,
                style: theme.bodySmall?.copyWith(color: cc.textMuted),
              ),
            ],
            if (translated != null && !translated.synced) ...[
              const Divider(height: 32),
              SelectableText(
                translated.lines.join('\n'),
                key: const ValueKey('translated-plain'),
                style: theme.titleMedium?.copyWith(color: cc.textMuted),
              ),
            ],
          ],
        ),
      );
    }
    return _NoLyrics(track: track, onWrite: () => openLyricsEditor(context, widget.track));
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
          onAction: search,
          secondaryLabel: l.lyricsWrite,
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
          onAction: search,
          secondaryLabel: instrumental ? l.lyricsWriteAnyway : l.lyricsWrite,
          onSecondary: onWrite,
        );
    }
  }
}

/// One synced line: only the old and the new current row repaint on a change;
/// the colour fades instead of an Opacity layer.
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
  final VoidCallback onTap;
  final String text;
  final String? romanization, translation;

  @override
  State<_LyricRow> createState() => _LyricRowState();
}

class _LyricRowState extends State<_LyricRow> {
  late double _alpha = _alphaFor(widget.current.value);

  double _alphaFor(int cur) => cur < 0
      ? 0.55
      : (widget.index == cur ? 1.0 : (widget.index < cur ? 0.55 : 0.35));

  void _changed() {
    final a = _alphaFor(widget.current.value);
    if (a != _alpha) setState(() => _alpha = a);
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
    final big = theme.titleLarge;
    final small = theme.titleMedium?.copyWith(color: context.cc.textMuted);
    final roman = small?.copyWith(
      fontWeight: FontWeight.w500,
      // The current row takes the accent (alpha 1 only on that row).
      color: _alpha == 1.0 ? context.cc.accentSoft : small.color,
    );
    Color? fade(TextStyle? s, double a) =>
        s?.color?.withValues(alpha: a * (s.color?.a ?? 1));
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(CcDims.rGrid),
      // A one-line row is 44 dp: the tap area reaches 48 without moving the text (D-877).
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _alpha),
          duration: ccDuration(context, CcMotion.enter),
          builder: (_, a, _) => _merge(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.text, style: big?.copyWith(color: fade(big, a))),
                if (widget.romanization != null)
                  Text(
                    widget.romanization!,
                    key: ValueKey('romanized-${widget.index}'),
                    style: roman?.copyWith(color: fade(roman, a)),
                  ),
                if (widget.translation != null)
                  Text(
                    widget.translation!,
                    key: ValueKey('translated-${widget.index}'),
                    style: small?.copyWith(color: fade(small, a)),
                  ),
              ],
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }

  // One announcement for the original and its transliteration.
  Widget _merge(Widget child) =>
      widget.romanization == null ? child : MergeSemantics(child: child);
}

/// «Senza sincronia», «Traslitterazione non disponibile», «Scarico il dizionario cinese…».
class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          CcDims.margin,
          CcDims.gap8,
          CcDims.margin,
          0,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: CcDims.gap12,
          vertical: CcDims.gap8,
        ),
        decoration: BoxDecoration(
          color: cc.surface1,
          borderRadius: BorderRadius.circular(CcDims.rGrid),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 18, color: cc.textMuted),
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
