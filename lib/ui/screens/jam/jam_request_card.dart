import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../services/jam/jam_host.dart';
import '../../theme/tokens.dart';
import 'jam_parts.dart' show JamAvatar;

/// One join request. A pending one counts down and can be answered; an expired or
/// cancelled one can only be removed from the list.
class JamRequestCard extends StatelessWidget {
  const JamRequestCard({
    super.key,
    required this.request,
    required this.now,
    required this.onAccept,
    required this.onDecline,
    required this.onMore,
    required this.onRemove,
  });

  final JamRequest request;
  final DateTime now;

  /// Null while accepting is not possible (Jam full, or starting).
  final VoidCallback? onAccept;
  final VoidCallback onDecline, onMore, onRemove;

  /// Whole seconds left, rounded up.
  int get _left {
    final ms = request.receivedAt.add(request.ttl).difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final r = request;
    final waiting = r.status == JamRequestStatus.pending;
    // At big text the time goes under the name and the buttons one above the other.
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final Widget time;
    final left = _left;
    final ending = left < 60;
    time = Column(
      crossAxisAlignment: big ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(
          formatDuration(left * 1000),
          style: theme.labelLarge?.copyWith(
            color: ending ? cc.danger : cc.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(ending ? l.jamRequestEnding : l.jamRequestLeft,
            style: theme.labelSmall?.copyWith(color: ending ? cc.danger : null)),
      ],
    );

    final who = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          // Untrusted text: one line.
          r.fromName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: waiting ? cc.text : cc.textMuted),
        ),
        Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (r.friend) _Tag(icon: Icons.person_outline_rounded, label: l.jamFriendBadge),
            _Tag(
              icon: r.remote ? Icons.public_rounded : Icons.wifi_rounded,
              label: r.remote ? l.jamRequestRemote : l.jamRequestLan,
            ),
          ],
        ),
        if (!waiting)
          Text(
            r.status == JamRequestStatus.cancelled
                ? l.jamRequestCancelled
                : l.jamRequestExpiredAt(MaterialLocalizations.of(context)
                    .formatTimeOfDay(TimeOfDay.fromDateTime(r.receivedAt.add(r.ttl)))),
            style: theme.bodyMedium,
          ),
        if (waiting && big) time,
      ],
    );

    const minSize = Size(48, 48);
    Widget named(String label, VoidCallback? onTap, Widget button) =>
        Semantics(button: true, enabled: onTap != null, label: label, onTap: onTap, excludeSemantics: true, child: button);
    final decline = named(
      l.jamRequestDecline(r.fromName),
      onDecline,
      OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: minSize), onPressed: onDecline, child: Text(l.decline)),
    );
    final accept = named(
      l.jamRequestAccept(r.fromName),
      onAccept,
      FilledButton(style: FilledButton.styleFrom(minimumSize: minSize), onPressed: onAccept, child: Text(l.accept)),
    );
    final more = IconButton(
      tooltip: l.jamRequestMore(r.fromName),
      icon: const Icon(Icons.more_vert_rounded),
      onPressed: onMore,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.dockRadius),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CcDims.gap8,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: CcDims.gap12,
                children: [
                  ExcludeSemantics(
                    child: Opacity(opacity: waiting ? 1 : 0.6, child: JamAvatar(name: r.fromName, size: 44)),
                  ),
                  Expanded(child: who),
                  if (waiting && !big) time,
                ],
              ),
              if (!waiting)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: minSize),
                  onPressed: onRemove,
                  child: Text(l.jamRequestRemove),
                )
              else if (big) ...[
                accept,
                Row(spacing: CcDims.gap4, children: [Expanded(child: decline), more]),
              ] else
                Row(spacing: CcDims.gap8, children: [Expanded(child: decline), Expanded(child: accept), more]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: CcDims.gap4,
    children: [
      Icon(icon, size: 14, color: context.cc.textMuted),
      Flexible(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );
}
