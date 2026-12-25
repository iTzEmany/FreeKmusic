import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/jam_request_list.dart';
import '../../../services/jam/jam_host.dart';
import '../../theme/tokens.dart';
import 'jam_parts.dart' show JamAvatar;
import 'jam_requests_sheet.dart';

/// Lives with the shell: the notice at the top for requests not yet looked at, and
/// the sheet when [jamRequestsOpenProvider] asks for it. It listens on the container:
/// a page above the shell pauses the shell's own listeners.
class JamRequestsListener extends ConsumerStatefulWidget {
  const JamRequestsListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<JamRequestsListener> createState() => _JamRequestsListenerState();
}

class _JamRequestsListenerState extends ConsumerState<JamRequestsListener> {
  final _subs = <ProviderSubscription<Object?>>[];

  /// Requests the sheet has already shown: they raise no notice again.
  final _seen = <String>{};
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
      _serve();
      _sync();
    });
  }

  @override
  void dispose() {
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

  void _sync() {
    if (!mounted) return;
    final shown = ref.read(jamRequestsSheetShownProvider);
    final waiting = [
      for (final r in ref.read(jamRequestListProvider).requests)
        if (r.status == JamRequestStatus.pending) r.id,
    ];
    if (shown) _seen.addAll(waiting);
    final wanted = !shown && waiting.any((id) => !_seen.contains(id));
    if (wanted == _up) return;
    _up = wanted;
    final messenger = _messenger = ScaffoldMessenger.of(context);
    if (!wanted) {
      messenger.removeCurrentMaterialBanner();
      return;
    }
    // Elevated: it lies over the page instead of pushing it down.
    messenger.showMaterialBanner(const MaterialBanner(
      elevation: 1,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      dividerColor: Colors.transparent,
      // A screen with no app bar starts under the status bar.
      content: SafeArea(bottom: false, child: _NoticeCard()),
      actions: [SizedBox.shrink()], // one is required; «Vedi» sits in the card
    ));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One compact card for every waiting request; it follows the list and the Jam.
class _NoticeCard extends ConsumerWidget {
  const _NoticeCard();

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
            ],
          ),
        ),
      ),
    );
  }
}
