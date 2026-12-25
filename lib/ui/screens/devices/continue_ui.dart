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
import 'peer_card.dart';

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

/// «Continua» at the top of the devices sheet (mockup A). [onOutcome] runs after an outcome
/// (the sheet closes); `sent` says it was a send (a take is announced by the arrival listener).
class ContinueSection extends ConsumerStatefulWidget {
  const ContinueSection({super.key, required this.jamActive, required this.onOutcome});

  final bool jamActive;
  final void Function(ContinueOutcome outcome, {required bool sent}) onOutcome;

  @override
  ConsumerState<ContinueSection> createState() => _ContinueSectionState();
}

class _ContinueSectionState extends ConsumerState<ContinueSection> {
  bool _pending = false; // a tap is under way: another would only get «busy» and close the sheet

  @override
  Widget build(BuildContext context) {
    final peers = ref.watch(continueProvider.select((s) => s.peers));
    final locked = _pending || ref.watch(continueProvider.select((s) => s.busy));
    final jamActive = widget.jamActive;
    if (peers.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final cc = context.cc;
    final ctrl = ref.read(continueProvider.notifier);
    Future<void> go(Future<ContinueOutcome> Function() run, {required bool sent}) async {
      if (_pending) return;
      setState(() => _pending = true);
      final ContinueOutcome out;
      try {
        out = await run();
      } finally {
        if (mounted) setState(() => _pending = false);
      }
      widget.onOutcome(out, sent: sent);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.continueSection, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cc.textMuted)),
        const SizedBox(height: CcDims.gap4),
        for (final p in peers) ...[
          if (!p.capable || !p.reachable)
            _Row(peer: p, title: p.name, subtitle: p.capable ? l.continueUnreachable : l.continueOutdated)
          else ...[
            _Row(
              peer: p,
              title: l.continueOn(p.name),
              subtitle: p.nowPlaying == null ? l.continueIdle : null,
              onTap: jamActive || locked ? null : () => go(() => ctrl.sendTo(p.id), sent: true),
            ),
            if (p.nowPlaying != null)
              _Row(
                peer: p,
                title: l.continueFrom(p.name),
                subtitle: p.nowPlaying!.playing
                    ? l.continuePlayingThere(p.nowPlaying!.title)
                    : l.continuePausedThere(p.nowPlaying!.title),
                onTap: jamActive || locked ? null : () => go(() => ctrl.takeFrom(p.id), sent: false),
              ),
          ],
        ],
        if (jamActive)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: cc.textMuted),
                const SizedBox(width: CcDims.gap8),
                Expanded(
                  child: Text(
                    l.continueJamNote,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cc.textMuted),
                  ),
                ),
              ],
            ),
          ),
        const Divider(height: 24),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.peer, required this.title, this.subtitle, this.onTap});

  final ContinuePeer peer;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: onTap != null,
      leading: Icon(PeerCard.platformIcon(peer.peer.platform), color: onTap == null ? cc.textMuted : cc.accent),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: onTap == null ? null : const Icon(Icons.arrow_forward_rounded),
      onTap: onTap,
    );
  }
}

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
