import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/better_version_providers.dart';
import '../../../providers/library_check_providers.dart';
import '../../../providers/preview_providers.dart';
import '../../../services/library/better_version.dart';
import '../../../core/online/yt_types.dart' show DownloadProgress;
import '../../theme/tokens.dart';
import '../../../core/theme/cc_colors.dart';
import '../../widgets/cc_sheet.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/show_msg.dart';

/// «Cerca una versione migliore» (R-353..R-356): searches and downloads, then
/// compares old and new; nothing changes until «Sostituisci» (after a listen).
Future<void> showBetterVersionSheet(BuildContext context, Track track) {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  return showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierLabel: l.close,
    builder: (_) => _BetterVersionBody(track: track, messenger: messenger),
  );
}

class _BetterVersionBody extends ConsumerStatefulWidget {
  const _BetterVersionBody({required this.track, required this.messenger});
  final Track track;
  final ScaffoldMessengerState messenger;

  @override
  ConsumerState<_BetterVersionBody> createState() => _BetterVersionBodyState();
}

class _BetterVersionBodyState extends ConsumerState<_BetterVersionBody> {
  static const _newId = -1; // the preview id of the found file (never a library id)

  final _cancel = CancelToken();
  late final BetterVersionService _service;
  late final PreviewNotifier _preview; // read once: `ref` is unsafe in dispose
  BetterVersionCandidate? _cand;
  bool _searching = true, _busy = false, _listened = false;
  ReplaceCause? _error;
  double? _progress;

  @override
  void initState() {
    super.initState();
    _service = ref.read(betterVersionServiceProvider);
    _preview = ref.read(previewProvider.notifier);
    unawaited(_search());
  }

  Future<void> _search() async {
    try {
      final c = await _service.search(
        widget.track,
        cancel: _cancel,
        onProgress: (DownloadProgress e) {
          if (mounted && e.total > 0) setState(() => _progress = e.received / e.total);
        },
      );
      if (!mounted) {
        if (c != null) unawaited(_service.discard(c)); // closed while downloading
        return;
      }
      setState(() {
        _cand = c;
        _searching = false;
      });
    } on BetterVersionException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.cause;
        _searching = false;
      });
    }
  }

  @override
  void dispose() {
    _cancel.cancel();
    unawaited(_preview.stop());
    final c = _cand;
    if (c != null && !_replaced && !_busy) unawaited(_service.discard(c)); // dismissed: the temp file never stays (a running replace drops it itself)
    super.dispose();
  }

  bool _replaced = false;

  Track _newTrack(BetterVersionCandidate c) =>
      c.track.copyWith(id: _newId, path: c.tempPath, durationMs: c.durationMs ?? c.oldDurationMs);

  Future<void> _toggle(Track t) async {
    if (ref.read(previewProvider).trackId == t.id) return _preview.stop();
    if (t.id == _newId) setState(() => _listened = true); // «Sostituisci» needs the NEW file heard
    await _preview.start(t);
  }

  Future<void> _replace(BetterVersionCandidate c) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await _preview.stop();
    final r = await _service.replace(c);
    if (!mounted) return;
    if (r.ok) {
      _replaced = true;
      ref.read(libraryCheckActionsProvider).refresh(); // counts, lists and the trash row follow
      widget.messenger.hideCurrentSnackBar();
      showMsgOn(widget.messenger, r.trimDropped ? '${context.l10n.betterReplaced} ${context.l10n.trimDroppedNotice}' : context.l10n.betterReplaced);
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = r.cause;
      });
    }
  }

  Future<void> _discard() async {
    final c = _cand;
    if (c != null) {
      _replaced = true; // handled here
      await _service.discard(c);
    }
    if (mounted) Navigator.pop(context);
  }

  String _errorText(ReplaceCause c) => switch (c) {
    ReplaceCause.network => context.l10n.betterErrNetwork,
    ReplaceCause.deleteRefused => context.l10n.betterErrDeleteRefused,
    ReplaceCause.io => context.l10n.betterErrIo,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final t = Theme.of(context).textTheme;
    final c = _cand;
    final playing = ref.watch(previewProvider).trackId;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CcDims.margin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.betterTitle, style: t.titleLarge),
            const SizedBox(height: CcDims.gap4),
            Text(
              widget.track.title,
              style: t.bodyMedium?.copyWith(color: cc.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: CcDims.gap16),
            if (_searching) ...[
              LinearProgressIndicator(value: _progress, minHeight: 3),
              const SizedBox(height: CcDims.gap8),
              Text(_progress == null ? l.betterSearching : l.betterDownloading, style: t.bodyMedium),
              const SizedBox(height: CcDims.gap16),
              OutlinedButton(
                onPressed: () {
                  _cancel.cancel();
                  Navigator.pop(context);
                },
                child: Text(l.cancel),
              ),
            ] else if (c == null) ...[
              Text(_error != null ? _errorText(_error!) : l.betterNotFound, style: t.bodyMedium),
              const SizedBox(height: CcDims.gap16),
              OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.close)),
            ] else ...[
              _compare(c, playing, l, t, cc),
              if (_error != null) ...[
                const SizedBox(height: CcDims.gap8),
                Text(_errorText(_error!), style: t.bodyMedium?.copyWith(color: cc.error)),
              ],
              const SizedBox(height: CcDims.gap16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: _busy ? null : _discard, child: Text(l.betterDiscard)),
                  ),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    flex: 2,
                    // The light button (D-800): not the accent purple.
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: cc.text, foregroundColor: cc.bg),
                      onPressed: _busy || !_listened ? null : () => _replace(c),
                      child: Text(l.betterReplace),
                    ),
                  ),
                ],
              ),
              if (!_listened)
                Padding(
                  padding: const EdgeInsets.only(top: CcDims.gap8),
                  child: Text(l.betterListenFirst, style: t.bodySmall?.copyWith(color: cc.textMuted)),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _compare(BetterVersionCandidate c, int? playing, AppLocalizations l, TextTheme t, CcColors cc) {
    final newT = _newTrack(c);
    final gap = ((c.durationMs ?? 0) - c.oldDurationMs) ~/ 1000;
    String kbps(int? v) => v == null ? '—' : '$v kbps';
    Widget listen(Track tr, String label) => Row(
      children: [
        IconButton(
          tooltip: label,
          icon: Icon(playing == tr.id ? Icons.stop_rounded : Icons.play_arrow_rounded),
          onPressed: _busy ? null : () => _toggle(tr),
        ),
        Text(formatDuration(tr.durationMs), style: t.bodySmall?.copyWith(color: cc.textMuted)),
      ],
    );
    Widget row(String label, String a, String b) => Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: t.bodySmall?.copyWith(color: cc.textMuted))),
          Text(a, style: t.titleSmall),
          const Padding(padding: EdgeInsets.symmetric(horizontal: CcDims.gap8), child: Icon(Icons.arrow_forward_rounded, size: 18)),
          Text(b, style: t.titleSmall),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: listen(widget.track, l.betterListenNow)),
            Expanded(child: listen(newT, l.betterListenFound)),
          ],
        ),
        Row(
          children: [
            Expanded(child: Text(l.betterNow, style: t.bodySmall)),
            Expanded(child: Text(l.betterFound, style: t.bodySmall)),
          ],
        ),
        const SizedBox(height: CcDims.gap8),
        row(l.betterQuality, kbps(c.oldKbps), kbps(c.kbps)),
        row(l.betterDuration, formatDuration(c.oldDurationMs), formatDuration(c.durationMs ?? 0)),
        row(l.betterFormat, c.oldFormat, c.format ?? '—'),
        if (c.truncated)
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap8),
            child: Text(l.betterTruncated(gap), style: t.bodySmall?.copyWith(color: cc.textMuted)),
          ),
        Padding(
          padding: const EdgeInsets.only(top: CcDims.gap12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.delete_outline_rounded, size: 18),
              const SizedBox(width: CcDims.gap8),
              Expanded(child: Text(l.betterTrashNote, style: t.bodySmall?.copyWith(color: cc.textMuted))),
            ],
          ),
        ),
      ],
    );
  }
}
