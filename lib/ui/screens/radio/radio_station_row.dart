import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/radio_providers.dart';
import '../../../core/radio/radio_station.dart';
import '../../theme/app_theme.dart' show rowExtentOf;
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cover_badge.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/match_text.dart';
import '../../widgets/radio_art.dart';
import 'radio_actions.dart';
import 'radio_labels.dart';

const kRadioRowHeight = 64.0;

/// One station: favicon with the heart badge, name, «region · codec bitrate», ⋮. Tap plays,
/// long press (or ⋮) opens the details.
class RadioStationRow extends ConsumerWidget {
  const RadioStationRow({
    super.key,
    required this.station,
    required this.onTap,
    required this.onMore,
    this.unreachable = false,
    this.dragHandle,
    this.highlight,
    this.grows = false,
    this.onAir,
  });

  final RadioStation station;
  final VoidCallback onTap, onMore;

  /// Saved but Radio Browser says it no longer answers.
  final bool unreachable;

  /// Library › Radio: the grip to reorder.
  final Widget? dragHandle;

  /// The searched text, marked in the lens.
  final String? highlight;

  /// The row is as tall as its text, which wraps (not in a fixed-extent list).
  final bool grows;

  /// The title on air, only for the station that is playing.
  final String? onAir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final saved = ref.watch(savedRadioIdsProvider.select((s) => s.contains(station.id)));
    final line = [
      if (station.state.isNotEmpty) station.state,
      radioQualityLine(station),
    ].where((e) => e.isNotEmpty).join(', ');
    final lines = grows ? null : 1;
    final overflow = grows ? null : TextOverflow.ellipsis;
    final small = theme.bodySmall?.copyWith(color: unreachable ? cc.error : cc.textMuted);
    final air = onAir == null ? null : l.radioOnAirLine(onAir!);
    final extent = rowExtentOf(context, kRadioRowHeight);
    return FocusRing(
      child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: extent, maxHeight: grows ? double.infinity : extent),
      // The grip is outside: the row's long press would take the finger that waits before dragging.
      child: Row(children: [Expanded(child: InkWell(
        onTap: onTap,
        onLongPress: onMore,
        onSecondaryTap: onMore,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(CcDims.margin, grows ? CcDims.gap8 : 0, dragHandle == null ? CcDims.margin : 0, grows ? CcDims.gap8 : 0),
          child: Row(
            children: [
              // As the song mark: the badge on the cover, the whole cover toggles.
              Semantics(
                container: true,
                button: true,
                label: saved ? l.radioUnsave : l.radioSave,
                onTap: () => toggleSavedRadio(context, ref, station),
                excludeSemantics: true,
                child: GestureDetector(
                  key: ValueKey('radio-heart-${station.id}'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () => toggleSavedRadio(context, ref, station),
                  child: CustomPaint(
                    foregroundPainter: CoverBadgePainter(
                      icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: saved ? cc.accent : cc.textMuted,
                      fill: cc.bg,
                      size: CcDims.gap18,
                      box: CcDims.gap24,
                      direction: Directionality.of(context),
                    ),
                    child: RadioArt(station: station, size: CcDims.rowCover),
                  ),
                ),
              ),
              const SizedBox(width: CcDims.gap12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: grows ? MainAxisSize.min : MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MatchText(station.name, highlight, maxLines: lines, overflow: overflow, style: theme.bodyLarge),
                    if (air != null)
                      Text.rich(_onAirSpan(context, air), maxLines: lines, overflow: overflow, style: small)
                    else if (line.isNotEmpty || unreachable)
                      MatchText(
                        [if (unreachable) l.radioNotResponding, line].where((e) => e.isNotEmpty).join(', '),
                        highlight,
                        maxLines: lines,
                        overflow: overflow,
                        style: small,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l.moreActions,
                onPressed: onMore,
                icon: Icon(CatalogAction.more.icon, color: cc.textMuted),
              ),
            ],
          ),
        ),
      )),
      if (dragHandle case final grip?) Padding(padding: const EdgeInsetsDirectional.only(end: CcDims.margin), child: grip),
      ]),
      ),
    );
  }

  /// [air] with what comes before the title («In onda:») in the accent.
  TextSpan _onAirSpan(BuildContext context, String air) {
    final at = air.lastIndexOf(onAir!);
    if (at <= 0) return TextSpan(text: air);
    final label = TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700);
    return TextSpan(children: [TextSpan(text: air.substring(0, at), style: label), TextSpan(text: air.substring(at))]);
  }
}
