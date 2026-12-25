import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../services/jam/jam_guest.dart';
import '../../widgets/empty_state.dart';
import '../../../core/fire_and_log.dart';
import '../../../core/text/format_utils.dart';
import '../../../providers/jam_request_list.dart';
import '../../../services/jam/jam_host.dart';
import '../../theme/tokens.dart';
import '../../widgets/ring_progress.dart';
import 'jam_parts.dart' show JamAvatar;
import 'jam_player.dart';
import 'jam_remote_sheets.dart';
import '../../widgets/show_msg.dart';
import 'speaker_notices.dart';
import '../../widgets/cc_app_bar.dart';

/// The Jam: waiting for the answer, then the shared queue and controls.
class JamScreen extends ConsumerStatefulWidget {
  const JamScreen({super.key});

  @override
  ConsumerState<JamScreen> createState() => _JamScreenState();
}

class _JamScreenState extends ConsumerState<JamScreen> {
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    // An outcome set before this screen existed (e.g. «wait a moment»): ref.listen misses it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(jamProvider);
      final ctrl = ref.read(jamProvider.notifier);
      final sentAt = ctrl.requestSentAt;
      // An old «no answer» is not news, and its target may be gone.
      if (s.phase == JamPhase.idle && jamRetryable(s.outcome) && sentAt != null) {
        if (ref.read(jamClockProvider)().difference(sentAt) > jamOutcomeFresh) ctrl.reset();
      } else if (s.phase == JamPhase.idle && s.outcome != null) {
        final t = _outcomeText(context.l10n, s);
        _leave(t.isEmpty ? null : t);
      }
    });
  }

  void _leave(String? message) {
    if (_popped || !mounted) return;
    _popped = true;
    final ctrl = ref.read(jamProvider.notifier);
    final nav = Navigator.of(context);
    // Sheets opened from the player go with it (invite, panels, menu); a page opened
    // over this screen pauses the listener, so it stays. A screen already being
    // popped is left alone.
    final route = ModalRoute.of(context);
    if (route?.isActive ?? false) {
      nav.popUntil((r) => r == route);
      nav.pop();
    }
    if (message != null) {
      showMsg(context, message);
    }
    Future<void>.microtask(ctrl.reset);
  }

  String _outcomeText(AppLocalizations l, JamUiState s) => switch (s.outcome) {
    JamJoinOutcome.declined => s.peerName.isEmpty ? l.jamDeclinedHost : l.jamDeclined(s.peerName),
    JamJoinOutcome.busy => s.peerName.isEmpty ? l.jamBusyHost : l.jamBusy(s.peerName),
    JamJoinOutcome.cancelled => '',
    JamJoinOutcome.tooSoon => l.jamTooSoon,
    JamJoinOutcome.expired => l.jamHostNoAnswer,
    JamJoinOutcome.codeInvalid => l.jamCodeInvalid,
    JamJoinOutcome.codeExpired => l.jamCodeExpired,
    JamJoinOutcome.customBroker => l.jamCustomBroker,
    _ => l.jamUnreachable,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(jamProvider);
    ref.listen(jamProvider, (prev, next) {
      final l = context.l10n;
      if (next.phase == JamPhase.idle && next.outcome != null && !jamRetryable(next.outcome)) {
        final t = _outcomeText(l, next);
        _leave(t.isEmpty ? null : t);
      } else if (next.phase == JamPhase.ended) {
        _leave(next.lost ? l.jamLost : next.left ? l.jamLeft : l.jamEnded);
      }
    });
    final ctrl = ref.read(jamProvider.notifier);

    if (s.phase == JamPhase.requesting) {
      return JamRequesting(peerName: s.peerName, remote: s.remote, searching: s.searching, onCancel: ctrl.cancelRequest);
    }
    if (s.phase == JamPhase.idle && jamRetryable(s.outcome)) {
      return JamRefused(
        message: _outcomeText(l, s),
        onRetry: () {
          fireAndLog(ctrl.retryRequest(), 'jam: retry');
          // Budget spent: the same refusal again, say it or the button looks dead.
          if (s.outcome == JamJoinOutcome.tooSoon && ref.read(jamProvider).outcome == s.outcome) {
            showMsg(context, l.jamTooSoon);
          }
        },
        onClose: () => _leave(null),
        // Back, too, forgets the outcome: the next visit does not show it again.
        onLeft: () => fireAndLog(Future<void>.microtask(ctrl.reset), 'jam: reset'),
      );
    }

    final jam = s.jam;
    if (!s.active || jam == null) {
      return Scaffold(
        appBar: CcAppBar(title: l.jamTitle),
        body: EmptyState(
          icon: Icons.group_outlined,
          message: l.jamWaitingEmpty,
          actionLabel: l.jamEnterCode,
          onAction: () => JamJoinSheet.show(context),
          secondaryLabel: l.jamInviteShort,
          onSecondary: () => JamInviteSheet.show(context),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SpeakerAwayNotice(),
            const JamLinkNotice(),
            Expanded(child: JamPlayerView(state: s)),
          ],
        ),
      ),
    );
  }
}

/// Outcomes after which the same request can be sent again.
bool jamRetryable(JamJoinOutcome? o) =>
    o == JamJoinOutcome.expired || o == JamJoinOutcome.busy || o == JamJoinOutcome.tooSoon;

/// The asker's side while the host has not answered.
class JamRequesting extends ConsumerWidget {
  const JamRequesting({
    super.key,
    required this.peerName,
    required this.remote,
    required this.searching,
    required this.onCancel,
  });

  final String peerName;
  final bool remote, searching;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ttl = remote ? jamRemoteRequestTtl : jamRequestTtl;
    final sentAt = ref.read(jamProvider.notifier).requestSentAt;
    return _AskPage(
      children: [
        _PulsingAvatars(names: [peerName]),
        Text(
          searching
              ? l.jamLooking
              : peerName.isEmpty
              ? l.jamWaitingHost
              : l.jamWaiting(peerName),
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (!searching) Text(l.jamAskHint(ttl.inMinutes), textAlign: TextAlign.center),
        if (!searching && sentAt != null) _Countdown(key: ValueKey(sentAt), sentAt: sentAt, ttl: ttl),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(CcDims.gap48, CcDims.gap48)),
          onPressed: onCancel,
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

/// No answer, or «not now»: «Chiudi» or the same request again.
class JamRefused extends StatelessWidget {
  const JamRefused({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onClose,
    required this.onLeft,
  });

  final String message;
  final VoidCallback onRetry, onClose, onLeft;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const minSize = Size(CcDims.gap48, CcDims.gap48);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) onLeft();
      },
      child: _AskPage(
        children: [
          Icon(Icons.schedule_rounded, size: CcDims.gap48, color: context.cc.textMuted),
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap8,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: minSize),
                onPressed: onClose,
                child: Text(l.close),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: minSize),
                onPressed: onRetry,
                child: Text(l.retry),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A centred column under the «Jam» bar; scrolls at big text.
class _AskPage extends StatelessWidget {
  const _AskPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: CcAppBar(title: context.l10n.jamTitle),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CcDims.gap24),
        child: Column(mainAxisSize: MainAxisSize.min, spacing: CcDims.gap16, children: children),
      ),
    ),
  );
}

/// «Scade tra 4:48» with its bar, driven by one animation over the time left.
class _Countdown extends ConsumerStatefulWidget {
  const _Countdown({super.key, required this.sentAt, required this.ttl});

  final DateTime sentAt;
  final Duration ttl;

  @override
  ConsumerState<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<_Countdown> with SingleTickerProviderStateMixin {
  late final Duration _left = () {
    final d = widget.sentAt.add(widget.ttl).difference(ref.read(jamClockProvider)());
    return d.isNegative ? Duration.zero : d;
  }();

  // It is a clock, not decoration: «Riduci animazioni» must not speed it up.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _left,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final left = _left * (1 - _c.value);
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(
          spacing: CcDims.gap4,
          children: [
            ExcludeSemantics(
              child: LinearProgressIndicator(value: left.inMilliseconds / widget.ttl.inMilliseconds),
            ),
            Text(context.l10n.jamAskLeft(formatDuration(left.inMilliseconds + 999))),
          ],
        ),
      );
    },
  );
}

/// Avatars that pulse while the other device answers (still when the user
/// asked for fewer animations).
class _PulsingAvatars extends StatefulWidget {
  const _PulsingAvatars({required this.names});

  final List<String> names;

  @override
  State<_PulsingAvatars> createState() => _PulsingAvatarsState();
}

class _PulsingAvatarsState extends State<_PulsingAvatars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: CcTiming.avatarPulse,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final n in widget.names)
          Transform.scale(
            scale: 1 + 0.12 * _c.value,
            child: RingProgress(
              size: 96,
              stroke: 4,
              live: true,
              child: JamAvatar(
                name: n,
                size: RingProgress.innerSize(96, stroke: 4),
              ),
            ),
          ),
      ],
    ),
  );
}
