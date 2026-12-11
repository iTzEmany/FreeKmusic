import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/share/move_eta.dart';
import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';

/// Progress of a move on either device (mockup A): the «Dati / File» stage, percent, N of M files, bytes,
/// time left from the recent speed, the file now (new device) and, every 25%, a spoken update (R-375, R-380).
class MoveProgressView extends StatefulWidget {
  const MoveProgressView({
    super.key,
    required this.doneBytes,
    required this.totalBytes,
    required this.fileNo,
    required this.totalFiles,
    this.files = true,
    this.current,
    this.verifiedBytes = 0,
  });

  final int doneBytes, totalBytes, fileNo, totalFiles;

  /// Part of [doneBytes] that was only checked, not transferred: left out of the speed.
  final int verifiedBytes;

  /// True while the audio files travel, false in the «Dati» stage (backup and library).
  final bool files;
  final String? current;

  @override
  State<MoveProgressView> createState() => _MoveProgressViewState();
}

class _MoveProgressViewState extends State<MoveProgressView> {
  final _eta = MoveEta();
  int _announced = 0;
  Timer? _tick;
  final _ticks = ValueNotifier<int>(0);

  double? get _value => widget.totalBytes <= 0
      ? null
      : (widget.doneBytes / widget.totalBytes).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _eta.add(widget.doneBytes - widget.verifiedBytes);
    // A stall sends no update: look again so the old estimate goes away.
    _tick = Timer.periodic(CcTiming.slowTick, (_) => _ticks.value++);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _ticks.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MoveProgressView old) {
    super.didUpdateWidget(old);
    if (widget.doneBytes != old.doneBytes) {
      _eta.add(widget.doneBytes - widget.verifiedBytes);
    }
    final v = _value;
    if (!widget.files || v == null) return;
    final step = (v * 100).floor() ~/ 25;
    if (step > _announced) {
      _announced = step;
      SemanticsService.sendAnnouncement(
        View.of(context),
        context.l10n.moveAnnounce(step * 25),
        Directionality.of(context),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, cc = context.cc;
    final v = _value, pct = v == null ? null : (v * 100).round();
    Widget stage(String text, bool on) => Expanded(
      child: Semantics(
        selected: on,
        label: text,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? cc.accent : cc.surface3,
            borderRadius: BorderRadius.circular(CcDims.rGrid),
          ),
          child: Text(text),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            stage(l.moveStageData, !widget.files),
            const SizedBox(width: CcDims.gap6),
            stage(l.moveStageFiles, widget.files),
          ],
        ),
        const SizedBox(height: CcDims.gap16),
        Semantics(
          label: l.moveProgressLabel,
          value: pct == null ? null : '$pct%',
          child: LinearProgressIndicator(value: v ?? 0),
        ),
        const SizedBox(height: CcDims.gap8),
        if (pct != null)
          Text('$pct%', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: CcDims.gap12),
        if (widget.files && widget.totalFiles > 0)
          Text(l.moveFilesCount('${widget.fileNo}', '${widget.totalFiles}')),
        Text(
          l.moveProgress(
            formatBytes(widget.doneBytes),
            formatBytes(widget.totalBytes),
          ),
        ),
        // Only the estimate redraws on the tick (F-406).
        ValueListenableBuilder<int>(
          valueListenable: _ticks,
          builder: (_, _, _) {
            final secs = _eta.secondsLeft(
              widget.totalBytes - widget.verifiedBytes,
            );
            if (secs == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Text(
                '${l.moveEtaLabel}: ${l.moveEta((secs / 60).ceil())}',
                style: TextStyle(color: cc.textMuted),
              ),
            );
          },
        ),
        if (widget.current != null)
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap8),
            child: Text(
              l.moveCurrent(widget.current!),
              style: TextStyle(color: cc.textMuted),
            ),
          ),
        const SizedBox(height: CcDims.gap16),
        Text(l.moveKeepHint, style: TextStyle(color: cc.textMuted)),
      ],
    );
  }
}
