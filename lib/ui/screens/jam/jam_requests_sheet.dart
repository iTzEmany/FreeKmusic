import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/fire_and_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/jam_request_list.dart';
import '../../../services/jam/jam_host.dart';
import '../../../services/jam/jam_models.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/duration_choice_sheet.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/top_route.dart';
import 'jam_remote_sheets.dart';
import 'jam_request_card.dart';
import 'jam_screen.dart';

/// The sheet with every join request; does nothing when it is already up.
/// Closing it, in any way, never answers.
Future<void> showJamRequestsSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(jamRequestsSheetShownProvider)) return;
  final shown = container.read(jamRequestsSheetShownProvider.notifier)..set(true);
  final over = container.read(topRouteProvider).covered;
  try {
    await showCcSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(CcDims.rPanel))),
      builder: (_) => _RequestsSheet(over: over),
    );
  } finally {
    shown.set(false);
  }
}

class _RequestsSheet extends ConsumerStatefulWidget {
  const _RequestsSheet({required this.over});

  /// Opened on top of another modal: with nothing left to answer it gives the place back.
  final bool over;

  @override
  ConsumerState<_RequestsSheet> createState() => _RequestsSheetState();
}

class _RequestsSheetState extends ConsumerState<_RequestsSheet> with WidgetsBindingObserver {
  /// The countdown tick, only while the sheet is up and the app in front.
  Timer? _tick;

  /// Every request drawn so far: an expired or cancelled one stays where the finger is.
  final _drawn = <String, JamRequest>{};
  final _removed = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = WidgetsBinding.instance.lifecycleState;
    if (s == null || s == AppLifecycleState.resumed) _start();
  }

  void _leave() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final nav = Navigator.of(context);
    route.isCurrent ? nav.pop() : nav.removeRoute(route);
  });

  void _start() => _tick ??= Timer.periodic(CcTiming.tick, (_) => setState(() {}));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
      setState(() {});
    } else {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _accept(JamRequest r, {bool always = false}) async {
    final nav = Navigator.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final wasActive = container.read(jamProvider).active;
    final list = container.read(jamRequestListProvider.notifier);
    try {
      final done = always ? list.acceptAlways(r) : list.accept(r);
      setState(() {}); // the other cards are off while this one starts the Jam
      await done;
    } on Object catch (e, st) {
      AppLog.w('jam: accept failed', e, st);
    }
    if (mounted) setState(() {});
    // This accept started the Jam and nobody else waits: go to it.
    if (wasActive || !nav.mounted || !container.read(jamProvider).active) return;
    if (container.read(jamRequestListProvider).waiting > 0) return;
    nav.popUntil((r) => r is! PopupRoute); // this sheet and whatever lies under it
    fireAndLog(nav.push(MaterialPageRoute<void>(builder: (_) => const JamScreen())), 'jam: open');
  }

  Future<void> _suspend(JamRequest r) async {
    final l = context.l10n;
    final list = ref.read(jamRequestListProvider.notifier);
    final v = await showDurationChoiceSheet(context,
        title: l.jamSuspendTitle,
        // «Until the Jam ends» means nothing with no Jam running.
        endLabel: ref.read(jamProvider).active ? l.jamUntilJamEnds : null);
    if (v != null) list.suspend(r, v == -1 ? null : Duration(minutes: v));
  }

  void _more(JamRequest r, {required bool canAccept}) {
    final l = context.l10n;
    fireAndLog(showCcActionSheet<void>(
      context: context,
      title: r.fromName,
      groups: [
        [
          if (r.friend && canAccept)
            CcAction(icon: Icons.check_rounded, label: l.jamAcceptAlways, onTap: () => _accept(r, always: true)),
          CcAction(icon: Icons.schedule_rounded, label: l.jamDoNotDisturb, onTap: () => _suspend(r)),
          CcAction(
            icon: Icons.block_rounded,
            label: l.jamBlock,
            destructive: true,
            onTap: () => ref.read(jamRequestListProvider.notifier).block(r),
          ),
        ],
      ],
    ), 'jam: request menu');
  }

  /// Closes the sheet first: the invitation is not stacked on it.
  void _invite() {
    final nav = Navigator.of(context);
    nav.pop();
    fireAndLog(JamInviteSheet.show(nav.context), 'jam: invite');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = ref.watch(jamRequestListProvider);
    final s = ref.watch(jamProvider);
    final listed = {for (final r in list.requests) r.id};
    // Who asked again has one card: the request replaced is dropped for good.
    final asking = {for (final r in list.requests) r.fromId};
    _drawn.removeWhere((id, r) => !listed.contains(id) && asking.contains(r.fromId));
    for (final r in list.requests) {
      _drawn[r.id] = r;
    }
    final cards = [
      ...list.requests,
      // The host forgot them; answered ones are gone for good.
      ..._drawn.values.where((r) =>
          !listed.contains(r.id) &&
          (r.status == JamRequestStatus.expired || r.status == JamRequestStatus.cancelled)),
    ].where((r) => !_removed.contains(r.id)).toList();
    final people = s.active ? s.jam?.participants ?? const <JamParticipant>[] : const <JamParticipant>[];
    final full = people.length >= maxJamParticipants;
    // Another accept is starting the Jam: a second one would be dropped.
    final starting = !s.active && ref.read(jamProvider.notifier).hostStarting;
    final dialog = ccSheetIsDialog(context);
    final height = MediaQuery.sizeOf(context).height;
    final bottom = MediaQuery.paddingOf(context).bottom;

    if (widget.over && cards.isEmpty && !starting) _leave();

    Widget body;
    if (cards.isEmpty) {
      body = Center(
        heightFactor: 1,
        child: EmptyState(
          icon: Icons.group_outlined,
          message: l.jamRequestsEmpty,
          // A guest cannot invite.
          actionLabel: !s.active || s.isHost ? l.jamInviteShort : null,
          onAction: _invite,
        ),
      );
    } else {
      body = ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap16 + bottom),
        children: [
          if (list.waiting > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: CcDims.gap12),
              child: Text(s.active ? l.jamRequestsJoinHint(list.waiting) : l.jamRequestsStartHint(list.waiting)),
            ),
          if (full && list.waiting > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: CcDims.gap12),
              child: Semantics(
                liveRegion: true,
                child: Text(l.jamFull, style: TextStyle(color: context.cc.danger, fontWeight: FontWeight.w700)),
              ),
            ),
          for (final r in cards)
            Padding(
              key: ValueKey(r.id),
              padding: const EdgeInsets.only(bottom: CcDims.gap8),
              child: () {
                final canAccept = !starting && (!full || people.any((p) => p.id == r.fromId));
                return JamRequestCard(
                  request: r,
                  now: ref.read(jamClockProvider)(),
                  onAccept: canAccept ? () => _accept(r) : null,
                  onDecline: () => ref.read(jamRequestListProvider.notifier).decline(r),
                  onMore: () => _more(r, canAccept: canAccept),
                  onRemove: () => setState(() => _removed.add(r.id)),
                );
              }(),
            ),
        ],
      );
    }

    return ConstrainedBox(
      // A dialog is capped at 80 % of the window; a sheet leaves the screen behind visible.
      constraints: BoxConstraints(maxHeight: height * (dialog ? 0.8 : 0.85)),
      child: PanelShell(
        shrink: true,
        docked: dialog,
        onClose: () => Navigator.of(context).pop(),
        child: PanelPage(
          title: list.waiting > 0 ? l.jamRequestsTitleCount(list.waiting) : l.jamRequestsTitle,
          body: body,
        ),
      ),
    );
  }
}
