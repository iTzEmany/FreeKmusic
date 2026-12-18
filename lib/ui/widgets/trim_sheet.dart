import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import '../../core/text/format_utils.dart';
import '../../core/text/trim_time.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show kStreamKind;
import '../../data/repositories/track_trim.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/preview_providers.dart' show previewBackendFactoryProvider;
import '../../providers/player_streams.dart' show audioHandlerProvider;
import '../../providers/track_ops.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'trim_handles.dart';
import 'trim_preview.dart';

/// «Taglia inizio/fine» (R-381, D-1071): a bottom sheet on a phone, a centred 560 px window on desktop.
Future<void> showTrimSheet(BuildContext context, Track track) => showCcSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => TrimSheet(track: track),
);

class TrimSheet extends ConsumerStatefulWidget {
  const TrimSheet({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<TrimSheet> createState() => _TrimSheetState();
}

class _TrimSheetState extends ConsumerState<TrimSheet> {
  late int _start = widget.track.trimStartMs ?? 0;
  late int _end = widget.track.trimEndMs ?? _dur;
  late final TrimPreview _preview;
  late final AppLifecycleListener _lifecycle;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    // The handler is taken now: [dispose] runs after the element stopped answering to `ref`.
    final handler = ref.read(audioHandlerProvider);
    _preview = TrimPreview(
      ref.read(previewBackendFactoryProvider),
      pauseMain: () async {
        final was = handler.isPlaying;
        if (was) await handler.pause();
        return was;
      },
      resumeMain: handler.play,
    );
    _lifecycle = AppLifecycleListener(onPause: () => _preview.stop().ignore());
  }

  int get _dur => widget.track.durationMs;

  /// Why the points cannot be saved (R-384); null = fine.
  TrimError? get _error => checkTrim(_start == 0 ? null : _start, _end == _dur ? null : _end, _dur);

  @override
  void dispose() {
    _lifecycle.dispose();
    _preview.close().ignore(); // it logs its own failures
    super.dispose();
  }

  void _setStart(int ms) => setState(() => _start = ms.clamp(0, _end));

  void _setEnd(int ms) => setState(() => _end = ms.clamp(_start, _dur));

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final nav = Navigator.of(context);
    final err = await ref.read(trackOpsProvider).setTrim(widget.track.id, _start, _end);
    if (!mounted) return;
    if (err == null) return nav.pop();
    AppLog.w('trim sheet: save refused ($err)');
    setState(() {
      _saving = false;
      _saveError = _errorText(context.l10n, err);
    });
  }

  Future<void> _listen(bool fromStart) {
    final from = fromStart ? _start : math.max(0, _end - kTrimPreviewMs);
    final to = fromStart ? math.min(_end, _start + kTrimPreviewMs) : _end;
    return _preview.play(widget.track.path, from, to);
  }

  String _errorText(AppLocalizations l, TrimError e) => switch (e) {
    TrimError.negative => l.trimErrNegative,
    TrimError.pastEnd => l.trimErrPastEnd(formatDuration(_dur)),
    TrimError.tooShort => l.trimErrTooShort,
    TrimError.episode => l.trimErrEpisode,
    TrimError.notFound => l.trimErrNotFound,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.cc;
    final text = Theme.of(context).textTheme;
    final err = _error;
    final shown = err == null ? _saveError : _errorText(l, err);
    final played = formatDuration(math.max(0, _end - _start));
    final canListen = widget.track.kind != kStreamKind && !widget.track.missing;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap8, CcDims.gap16, CcDims.gap16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(l.trimMenuEntry, style: text.titleMedium)),
          Text(
            l.trimSheetSubtitle(widget.track.title, formatDuration(_dur)),
            style: text.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: CcDims.gap8),
          TrimBar(
            durationMs: _dur,
            startMs: _start,
            endMs: _end,
            onStart: _setStart,
            onEnd: _setEnd,
            startLabel: l.trimStart,
            endLabel: l.trimEnd,
          ),
          Padding(
            // The bar's ends are half a handle in from the sheet's edges.
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text('0:00', style: text.labelSmall), Text(formatDuration(_dur), style: text.labelSmall)],
            ),
          ),
          const SizedBox(height: CcDims.gap12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(l.trimPlayedLabel, style: text.labelLarge?.copyWith(color: c.textMuted)),
              const SizedBox(width: CcDims.gap8),
              Text(played, style: text.displaySmall?.copyWith(color: err == null ? c.text : c.error)),
            ],
          ),
          if (shown != null)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap6),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: c.error),
                  const SizedBox(width: CcDims.gap8),
                  Expanded(child: Text(shown, style: text.labelLarge?.copyWith(color: c.error))),
                ],
              ),
            ),
          _stepper(l.trimStart, _start, _setStart),
          _stepper(l.trimEnd, _end, _setEnd),
          if (canListen)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap12),
              child: Row(
                children: [
                  Expanded(child: _previewButton(l.trimPreviewStart, () => _listen(true))),
                  const SizedBox(width: CcDims.gap8),
                  Expanded(child: _previewButton(l.trimPreviewEnd, () => _listen(false))),
                ],
              ),
            ),
          const SizedBox(height: CcDims.gap8),
          Row(
            children: [
              // Takes what the buttons leave: «Ripristina intero» is the one that gives way on a narrow phone.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _start = 0;
                      _end = _dur;
                    }),
                    child: Text(l.trimRestoreWhole, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
              const SizedBox(width: CcDims.gap4),
              FilledButton(onPressed: err == null && !_saving ? _save : null, child: Text(l.save)),
            ],
          ),
        ],
      ),
    ));
  }

  Widget _previewButton(String label, VoidCallback onTap) => FilledButton.tonalIcon(
    onPressed: onTap,
    icon: const Icon(Icons.play_arrow_rounded),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );

  /// «Inizio 0:35 [−] [+]»: the 1 s fine adjustment beside each time.
  Widget _stepper(String field, int ms, ValueChanged<int> set) {
    final l = context.l10n;
    final c = context.cc;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: CcDims.gap8),
      padding: const EdgeInsets.only(left: CcDims.gap16, right: CcDims.gap4, top: CcDims.gap4, bottom: CcDims.gap4),
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(CcDims.rCard)),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(field, style: text.bodySmall),
                  Text(formatTrimTime(ms), style: text.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
          ),
          IconButton.filledTonal(tooltip: l.trimStepBack(field), onPressed: () => set(ms - trimStepMs), icon: const Icon(Icons.remove_rounded)),
          IconButton.filledTonal(tooltip: l.trimStepForward(field), onPressed: () => set(ms + trimStepMs), icon: const Icon(Icons.add_rounded)),
        ],
      ),
    );
  }
}
