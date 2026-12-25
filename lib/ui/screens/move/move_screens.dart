import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/move_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../services/share/discovery.dart';
import '../../../services/share/move_apply.dart' show MoveMode;
import '../../../services/share/move_keepalive.dart';
import '../../../services/share/move_routes.dart' show MoveServed;
import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';
import '../settings/settings_group.dart' show SettingsGroup;
import '../share/pairing_dialogs.dart';
import 'move_confirm_dialog.dart';
import 'move_progress.dart';
import 'move_summary.dart';
import '../../theme/colored_background.dart' show CoversBackground;

/// One step of the procedure (mockup A): the four-segment phase bar, the content, the buttons at the bottom.
/// On a wide window it is a central panel.
class _MoveStep extends StatelessWidget {
  const _MoveStep({
    this.step,
    required this.title,
    required this.children,
    this.primary,
    this.onPrimary,
    this.secondary,
    this.onSecondary,
  });

  /// 0..3 = the segment that is on; null hides the bar (offer, roles).
  final int? step;
  final String title;
  final List<Widget> children;
  final String? primary, secondary;
  final VoidCallback? onPrimary, onSecondary;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, cc = context.cc;
    final names = [
      l.movePhasePair,
      l.movePhaseCheck,
      l.movePhaseCopy,
      l.movePhaseDone,
    ];
    final content = Padding(
      padding: const EdgeInsets.all(CcDims.gap24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (step != null) ...[
            Semantics(
              label: names[step!],
              child: Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: i < 3 ? CcDims.gap6 : 0),
                        decoration: BoxDecoration(
                          color: i <= step! ? cc.accent : cc.surface3,
                          borderRadius: BorderRadius.circular(CcDims.rBar),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: CcDims.gap8),
            Text(names[step!], style: TextStyle(color: cc.textMuted)),
            const SizedBox(height: CcDims.gap8),
          ],
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: CcDims.gap16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          if (primary != null)
            FilledButton(onPressed: onPrimary, child: Text(primary!)),
          if (secondary != null) ...[
            const SizedBox(height: CcDims.gap8),
            OutlinedButton(onPressed: onSecondary, child: Text(secondary!)),
          ],
        ],
      ),
    );
    return CoversBackground(active: true, child: Scaffold(
      backgroundColor: cc.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: MediaQuery.sizeOf(context).width >= 840
                ? Container(
                    height: 560,
                    decoration: BoxDecoration(
                      color: cc.surface1,
                      borderRadius: BorderRadius.circular(CcDims.rSheet),
                    ),
                    child: content,
                  )
                : content,
          ),
        ),
      ),
    ));
  }
}

Widget _note(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: CcDims.gap12),
  child: Text(text, style: TextStyle(color: context.cc.textMuted)),
);

/// First-run offer (R-367): skippable.
class MoveOfferScreen extends StatelessWidget {
  const MoveOfferScreen({
    super.key,
    required this.onReceive,
    required this.onSkip,
  });

  final VoidCallback onReceive, onSkip;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _MoveStep(
      title: l.moveOfferTitle,
      primary: l.moveReceive,
      onPrimary: onReceive,
      secondary: l.moveSkip,
      onSecondary: onSkip,
      children: [
        Semantics(
          container: true,
          label: '${l.moveOfferBody} ${l.moveOfferNote}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _note(context, l.moveOfferBody),
              _note(context, l.moveOfferNote),
            ],
          ),
        ),
      ],
    );
  }
}

/// The «Trasloco» entry of the settings: the two roles.
class MoveRolesScreen extends StatelessWidget {
  const MoveRolesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    void open(Widget s) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => s));
    return _MoveStep(
      title: l.moveSection,
      secondary: l.close,
      onSecondary: () => Navigator.of(context).maybePop(),
      children: [
        _note(context, l.moveSectionHint),
        _role(
          context,
          Icons.upload_outlined,
          l.moveSend,
          l.moveSendHint,
          () => open(const MoveSendScreen()),
        ),
        _role(
          context,
          Icons.download_outlined,
          l.moveReceive,
          l.moveReceiveHint,
          () => open(const MoveReceiveScreen()),
        ),
      ],
    );
  }

  Widget _role(
    BuildContext context,
    IconData icon,
    String title,
    String hint,
    VoidCallback onTap,
  ) => Semantics(
    button: true,
    label: '$title. $hint',
    onTap: onTap,
    excludeSemantics: true,
    child: SettingsGroup(children: [
      ListTile(leading: Icon(icon), title: Text(title), subtitle: Text(hint), onTap: onTap),
    ]),
  );
}

/// «Manda da qui» (the old device): pick the new one, pair, answer «Mandare tutto a …?».
class MoveSendScreen extends ConsumerStatefulWidget {
  const MoveSendScreen({super.key});

  @override
  ConsumerState<MoveSendScreen> createState() => _MoveSendScreenState();
}

class _MoveSendScreenState extends ConsumerState<MoveSendScreen> {
  late final ShareHubNotifier _hub = ref.read(shareHubProvider.notifier);
  late final MoveKeepAlive _keep = ref.read(moveKeepAliveProvider);
  bool _waiting = false, _sending = false, _ended = false;

  @override
  void initState() {
    super.initState();
    _hub.enter();
    _hub.onMoveEnd = () {
      if (mounted && _sending) setState(() => _ended = true);
      _keep.stop();
    };
    _hub.onMoveConfirm = (name) async {
      if (!mounted) return false;
      final ok = await showMoveConfirmDialog(context, name);
      if (ok && mounted) {
        _hub.moveServed.value = const MoveServed();
        _keepAwake();
        setState(() => _sending = true);
      }
      return ok;
    };
  }

  void _keepAwake() {
    final l = context.l10n;
    _keep.start(
      title: l.moveKeepTitle,
      text: l.moveKeepText,
      disable: l.moveKeepStop,
    );
  }

  /// «Annulla» on the old device: the token ends, the new one stops; nothing here was changed.
  void _stopSending() {
    _hub.moveServer.end();
    _keep.stop();
    setState(() => _ended = true);
  }

  @override
  void dispose() {
    _keep.stop();
    _hub
      ..onMoveConfirm = null
      ..onMoveEnd = null
      ..leave();
    super.dispose();
  }

  Future<void> _pick(Peer peer) async {
    // Always pair, even a known device: the new side only starts after a pairing request (re-pairing keeps the flags).
    if (await pairFlow(context, ref, peer) && mounted) {
      setState(() => _waiting = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    void close() => Navigator.of(context).maybePop();
    if (_sending && _ended) {
      return _MoveStep(
        step: 3,
        title: l.moveSendEnded,
        primary: l.close,
        onPrimary: close,
        children: [_note(context, l.moveSendEndedBody)],
      );
    }
    if (_sending) {
      return _MoveStep(
        step: 2,
        title: l.moveSending,
        secondary: l.cancel,
        onSecondary: _stopSending,
        children: [
          ValueListenableBuilder<MoveServed>(
            valueListenable: _hub.moveServed,
            builder: (_, v, _) => MoveProgressView(
              doneBytes: v.bytes,
              totalBytes: v.totalBytes,
              fileNo: v.files,
              totalFiles: v.totalFiles,
              files: !v.backup,
            ),
          ),
          const SizedBox(height: CcDims.gap12),
          _note(context, l.moveSendingBody),
        ],
      );
    }
    if (_waiting) {
      return _MoveStep(
        step: 1,
        title: l.moveSendWait,
        secondary: l.close,
        onSecondary: close,
        children: [_note(context, l.moveSendWaitBody)],
      );
    }
    final peers = [
      for (final p in ref.watch(shareHubProvider.select((s) => s.peers)))
        if (p.tlsPort != null) p,
    ];
    return _MoveStep(
      step: 0,
      title: l.movePickTitle,
      secondary: l.cancel,
      onSecondary: close,
      children: [
        _note(context, peers.isEmpty ? l.moveNoPeers : l.movePickBody),
        for (final p in peers)
          SettingsGroup(children: [
            ListTile(leading: const Icon(Icons.devices_outlined), title: Text(p.name), onTap: () => _pick(p)),
          ]),
      ],
    );
  }
}

/// «Ricevi qui» (the new device): the PIN, then check, copy, choose and apply, all driven by [moveProvider].
class MoveReceiveScreen extends ConsumerStatefulWidget {
  const MoveReceiveScreen({super.key});

  @override
  ConsumerState<MoveReceiveScreen> createState() => _MoveReceiveScreenState();
}

class _MoveReceiveScreenState extends ConsumerState<MoveReceiveScreen> {
  late final MoveController _move = ref.read(moveProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (ref.read(moveProvider).phase == MovePhase.idle) _move.receive();
    });
  }

  @override
  void dispose() {
    Future.microtask(_move.cancel); // not while the tree is being torn down
    super.dispose();
  }

  Future<void> _close() async {
    await _move.cancel();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(moveProvider);
    // Back is blocked while the library is being put in place: it cannot be stopped half way.
    return PopScope(
      canPop: s.phase != MovePhase.applying,
      child: _body(context, s),
    );
  }

  Widget _body(BuildContext context, MoveState s) {
    final l = context.l10n, cc = context.cc;
    switch (s.phase) {
      case MovePhase.resumable:
        return _MoveStep(
          title: l.moveResumeTitle,
          primary: l.moveResume,
          onPrimary: () => _move.resume(true),
          secondary: l.moveRestart,
          onSecondary: () => _move.resume(false),
          children: [_note(context, l.moveResumeBody(s.peerName ?? ''))],
        );
      case MovePhase.warning:
        return _MoveStep(
          step: 1,
          title: l.moveLiteTitle,
          primary: l.moveLiteContinue,
          onPrimary: _move.acknowledge,
          secondary: l.back,
          onSecondary: _close,
          children: [_note(context, l.moveLiteBody)],
        );
      case MovePhase.idle:
      case MovePhase.pairing:
        return _MoveStep(
          step: 0,
          title: l.movePinTitle,
          secondary: l.cancel,
          onSecondary: _close,
          children: [
            _note(context, l.movePinBody),
            if (s.peerName != null) _note(context, l.movePinFrom(s.peerName!)),
            if (s.pin != null)
              Semantics(
                label: '${l.movePinTitle} ${s.pin!.split('').join(' ')}',
                excludeSemantics: true,
                child: Center(
                  child: Text(
                    s.pin!,
                    style: Theme.of(context).textTheme.displayMedium
                        ?.copyWith(letterSpacing: 8, color: cc.accentSoft),
                  ),
                ),
              ),
            const SizedBox(height: CcDims.gap16),
            _note(context, l.moveWaitingPin),
            const LinearProgressIndicator(),
          ],
        );
      case MovePhase.checking:
      case MovePhase.confirming:
        final asking = s.phase == MovePhase.confirming;
        return _MoveStep(
          step: 1,
          title: asking ? l.moveAskingOld : l.moveChecking,
          secondary: l.cancel,
          onSecondary: _close,
          children: [
            if (asking)
              _note(
                context,
                s.waiting ? l.moveWaitOldBody : l.moveAskingOldBody,
              ),
            const LinearProgressIndicator(),
          ],
        );
      case MovePhase.choosing:
        return _MoveStep(
          step: 1,
          title: l.moveExistsTitle,
          secondary: l.cancel,
          onSecondary: _close,
          children: [
            _note(context, l.moveExistsBody),
            _choice(
              l.moveReplace,
              l.moveReplaceHint,
              () => _move.choose(MoveMode.replace),
            ),
            _choice(
              l.moveMerge,
              l.moveMergeHint,
              () => _move.choose(MoveMode.merge),
            ),
          ],
        );
      case MovePhase.copying:
        return _MoveStep(
          step: 2,
          title: l.moveCopying,
          secondary: l.cancel,
          onSecondary: _close,
          children: [
            MoveProgressView(
              doneBytes: s.doneBytes,
              totalBytes: s.totalBytes,
              fileNo: s.fileNo,
              totalFiles: s.totalFiles,
              current: s.current,
              verifiedBytes: s.verifiedBytes,
            ),
          ],
        );
      case MovePhase.applying:
        return _MoveStep(
          step: 2,
          title: l.moveApplying,
          children: [
            Semantics(
              label: l.moveProgressLabel,
              child: const LinearProgressIndicator(),
            ),
          ],
        );
      case MovePhase.done:
        return _MoveStep(
          step: 3,
          title: l.moveDoneTitle,
          primary: l.close,
          onPrimary: _close,
          children: [
            MoveSummaryView(
              tracks: s.tracks,
              playlists: s.playlists,
              copied: s.copied,
              skipped: s.skipped,
              issues: s.issues,
            ),
          ],
        );
      case MovePhase.error:
        final (title, body) = switch (s.problem) {
          MoveProblem.needsUpdate => (l.moveNeedsUpdate, l.moveNeedsUpdateBody),
          MoveProblem.updateThisDevice => (
            l.moveUpdateThis,
            l.moveUpdateThisBody,
          ),
          MoveProblem.insufficientSpace => (
            l.moveSpaceTitle,
            l.moveSpaceBody(
              formatBytes(s.needed ?? 0),
              formatBytes(s.free ?? 0),
            ),
          ),
          MoveProblem.declined => (l.moveSection, l.moveDeclined),
          MoveProblem.refused => (l.moveSection, l.moveRefused),
          MoveProblem.busy => (l.moveSection, l.moveBusy),
          MoveProblem.unreachable => (l.moveSection, l.moveUnreachable),
          MoveProblem.stopped => (l.moveSection, l.moveStoppedByOld),
          _ => (l.moveSection, l.moveFailed),
        };
        return _MoveStep(
          step: 1,
          title: title,
          primary: l.close,
          onPrimary: _close,
          children: [_note(context, body)],
        );
    }
  }

  Widget _choice(String title, String hint, VoidCallback onTap) =>
      SettingsGroup(children: [ListTile(title: Text(title), subtitle: Text(hint), onTap: onTap)]);
}
