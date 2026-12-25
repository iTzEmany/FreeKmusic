import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/jam_request_list.dart';
import '../../../services/jam/jam_host.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/top_route.dart';
import 'jam_parts.dart' show JamAvatar;
import 'jam_requests_sheet.dart';

/// Lives with the shell: the notice at the top for requests not yet looked at, and
/// the sheet when [jamRequestsOpenProvider] asks for it. A notice under a modal cannot be
/// reached: a request arriving while a sheet covers the page opens the requests sheet on it
/// by itself; over a dialog or a text being typed it waits for that to go. It listens on the container:
/// a page above the shell pauses the shell's own listeners.
class JamRequestsListener extends ConsumerStatefulWidget {
  const JamRequestsListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<JamRequestsListener> createState() => _JamRequestsListenerState();
}

class _JamRequestsListenerState extends ConsumerState<JamRequestsListener> {
  final _subs = <ProviderSubscription<Object?>>[];

  /// Requests the sheet has shown or the notice's button closed: they raise no notice again.
  final _seen = <String>{};

  /// Waiting at the last look; and those that arrived under a modal, still to be surfaced.
  var _known = <String>{};
  final _due = <String>{};
  late final TopRoute _top = ref.read(topRouteProvider);
  ScaffoldMessengerState? _messenger;
  var _up = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = ProviderScope.containerOf(context, listen: false);
      _subs
        ..add(c.listen(jamRequestsOpenProvider, (_, _) => _serve()))
        ..add(c.listen(jamRequestListProvider, (_, _) => _sync()))
        ..add(c.listen(jamRequestsSheetShownProvider, (_, _) => _sync()));
      _top.route.addListener(_later);
      _serve();
      _sync();
    });
  }

  @override
  void dispose() {
    _top.route.removeListener(_later);
    for (final s in _subs) {
      s.close();
    }
    final messenger = _messenger;
    if (_up && messenger != null) {
      // Not while the tree is being torn down.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (messenger.mounted) messenger.removeCurrentMaterialBanner();
      });
    }
    super.dispose();
  }

  void _serve() {
    if (mounted && ref.read(jamRequestsOpenProvider.notifier).take()) fireAndLog(showJamRequestsSheet(context), 'jam: requests sheet');
  }

  /// The route changes in the middle of a navigation: look once it is done.
  void _later() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Set<String> _waiting() => {
    for (final r in ref.read(jamRequestListProvider).requests)
      if (r.status == JamRequestStatus.pending) r.id,
  };

  bool get _typing => FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>() != null;

  void _sync() {
    if (!mounted) return;
    final shown = ref.read(jamRequestsSheetShownProvider);
    final waiting = _waiting();
    final covered = _top.covered;
    if (covered) {
      _due.addAll(waiting.difference(_known));
    } else {
      _due.clear();
    }
    _known = waiting;
    if (shown) _seen.addAll(waiting);
    final unseen = waiting.difference(_seen);
    final top = _top.route.value;
    final sheet = top is ModalBottomSheetRoute || top?.settings.name == kCcSheetRoute;
    if (!shown && sheet && !_typing && unseen.any(_due.contains)) {
      fireAndLog(showJamRequestsSheet(context), 'jam: requests sheet');
      return;
    }
    final wanted = !shown && !covered && unseen.isNotEmpty;
    if (wanted == _up) return;
    _up = wanted;
    final messenger = _messenger = ScaffoldMessenger.of(context);
    if (!wanted) {
      messenger.removeCurrentMaterialBanner();
      return;
    }
    // Elevated: it lies over the page instead of pushing it down.
    messenger.showMaterialBanner(MaterialBanner(
      elevation: 1,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      dividerColor: Colors.transparent,
      // A screen with no app bar starts under the status bar.
      content: SafeArea(bottom: false, child: _NoticeCard(onClose: _dismiss)),
      actions: const [SizedBox.shrink()], // one is required; «Vedi» sits in the card
    ));
  }

  /// The notice's close button: looked at, the requests stay in the list and in the counters.
  void _dismiss() {
    _seen.addAll(_waiting());
    _sync();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One compact card for every waiting request; it follows the list and the Jam.
class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final active = ref.watch(jamProvider.select((s) => s.active));
    final waiting = [
      for (final r in ref.watch(jamRequestListProvider).requests)
        if (r.status == JamRequestStatus.pending) r,
    ];
    if (waiting.isEmpty) return const SizedBox.shrink();
    final one = waiting.length == 1;
    final title = one
        ? waiting.single.fromName
        : active
        ? l.jamNoticeDesktopTitle(waiting.length)
        : l.jamRequestsToStart(waiting.length);
    final detail = one
        ? (active ? l.jamRequestsJoinHint(1) : l.jamRequestsStartHint(1))
        : waiting.map((r) => r.fromName).join(', ');
    const avatar = 32.0, step = 22.0;
    final shown = waiting.take(3).toList();
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(CcDims.gap8),
      child: Material(
        color: context.cc.surface2,
        elevation: 2,
        borderRadius: BorderRadius.circular(CcDims.dockRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.gap12, CcDims.gap8, CcDims.gap8, CcDims.gap8),
          child: Row(
            spacing: CcDims.gap10,
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width: avatar + step * (shown.length - 1),
                  height: avatar,
                  child: Stack(
                    children: [
                      for (final (i, r) in shown.indexed)
                        Positioned(left: step * i, child: JamAvatar(name: r.fromName, size: avatar)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.titleSmall),
                      Text(detail, maxLines: one ? 3 : 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(CcDims.gap48, CcDims.gap48)),
                onPressed: () => fireAndLog(showJamRequestsSheet(context), 'jam: requests sheet'),
                child: Text(l.jamRequestsSee),
              ),
              IconButton(tooltip: l.close, onPressed: onClose, icon: const Icon(Icons.close_rounded)),
            ],
          ),
        ),
      ),
    );
  }
}
