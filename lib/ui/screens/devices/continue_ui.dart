import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/continue_providers.dart';
import '../../../services/share/continue_routes.dart' show ContinueFailure;
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart' show showUndoSnack;
import '../../widgets/show_msg.dart';

/// The message of a failed handover.
String continueFailureText(AppLocalizations l, ContinueFailure f, String name) => switch (f) {
  ContinueFailure.unreachable => l.continueFailUnreachable(name),
  ContinueFailure.refused => l.continueFailRefused(name),
  ContinueFailure.timeout => l.continueFailTimeout(name),
  ContinueFailure.jam => l.continueJamNote,
  ContinueFailure.busy => l.continueFailBusy,
  ContinueFailure.outdated => l.continueFailOutdated(name),
  ContinueFailure.nothingPlaying => l.continueFailNothing,
  ContinueFailure.notRestored => l.continueNotRestored,
};

/// «In ascolto su nome · Riprendi qui»: shown on the departure while it waits (R-285).
class ResumeHereButton extends ConsumerWidget {
  const ResumeHereButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(continueProvider.select((s) => s.listeningOnName));
    if (name == null) return const SizedBox.shrink();
    final l = context.l10n;
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.only(bottom: CcDims.gap8),
      child: ActionChip(
        avatar: Icon(Icons.devices_rounded, size: 18, color: cc.accent),
        label: Text(l.continueListeningResume(name), maxLines: 1, overflow: TextOverflow.ellipsis),
        onPressed: () => unawaited(resumeHere(context, ref)),
      ),
    );
  }
}

/// «Riprendi qui»: pulls back from the arrival or resumes the own queue; says how it went.
Future<void> resumeHere(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final out = await ref.read(continueProvider.notifier).resumeHere();
  if (!out.ok) showMsgOn(messenger, continueFailureText(l, out.failure!, out.peerName));
}

/// App-wide: when this device becomes the arrival, «Continua da nome · Annulla» (~10 s),
/// with «N brani saltati» in the same line.
class ContinueArrivalListener extends ConsumerStatefulWidget {
  const ContinueArrivalListener({super.key});

  @override
  ConsumerState<ContinueArrivalListener> createState() => _ContinueArrivalListenerState();
}

class _ContinueArrivalListenerState extends ConsumerState<ContinueArrivalListener> {
  StreamSubscription<ContinueOutcome>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(continueProvider.notifier).arrivals.listen(_show);
  }

  void _show(ContinueOutcome o) {
    if (!mounted) return;
    final l = context.l10n;
    if (!o.ok) return showMsg(context, continueFailureText(l, o.failure!, o.peerName));
    final text = o.skipped > 0
        ? l.continueArrivedSkipped(o.peerName, l.continueSkipped(o.skipped))
        : l.continueArrived(o.peerName);
    showUndoSnack(
      context,
      text,
      () => unawaited(_undo()),
      duration: kContinueUndoWindow,
    );
  }

  Future<void> _undo() async {
    final ok = await ref.read(continueProvider.notifier).undo();
    if (!ok && mounted) showMsg(context, context.l10n.continueNotRestored);
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// «Su nome sta suonando brano · Continua qui · X» above the mini player and the desktop bar.
/// Never next to the «Riprendi qui» row: a paused departure has no pill.
class ContinueSuggestionPill extends ConsumerStatefulWidget {
  const ContinueSuggestionPill({super.key});

  @override
  ConsumerState<ContinueSuggestionPill> createState() => _ContinueSuggestionPillState();
}

class _ContinueSuggestionPillState extends ConsumerState<ContinueSuggestionPill> {
  bool _pending = false; // a second tap would only get «busy»

  Future<void> _take(ContinueSuggestion s) async {
    if (_pending) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    setState(() => _pending = true);
    final ContinueOutcome out;
    try {
      out = await ref.read(continueProvider.notifier).takeFrom(s.peerId);
    } finally {
      if (mounted) setState(() => _pending = false);
    }
    // A successful take is announced by ContinueArrivalListener.
    if (!out.ok) showMsgOn(messenger, continueFailureText(l, out.failure!, out.peerName));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(continueSuggestionProvider);
    final resumeRow = ref.watch(continueProvider.select((c) => c.listeningOnName)) != null;
    if (s == null || resumeRow) return const SizedBox.shrink();
    final l = context.l10n;
    final cc = context.cc;
    final track = s.artist.isEmpty ? s.title : '${s.title} - ${s.artist}';
    final text = l.continueSuggestion(s.peerName, track);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap4),
      child: Material(
        color: cc.surface2,
        shape: const StadiumBorder(),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: '$text. ${l.continueSuggestionAction}',
                excludeSemantics: true,
                onTap: _pending ? null : () => unawaited(_take(s)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _pending ? null : () => unawaited(_take(s)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(CcDims.gap12, CcDims.gap8, CcDims.gap4, CcDims.gap8),
                    child: Row(
                      children: [
                        Icon(Icons.devices_rounded, size: 18, color: cc.accent),
                        const SizedBox(width: CcDims.gap8),
                        Expanded(
                          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                        ),
                        const SizedBox(width: CcDims.gap8),
                        Text(
                          l.continueSuggestionAction,
                          style: style?.copyWith(color: cc.accentText, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l.continueSuggestionDismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () => ref.read(continueProvider.notifier).dismissSuggestion(s.trackKey),
            ),
          ],
        ),
      ),
    );
  }
}
