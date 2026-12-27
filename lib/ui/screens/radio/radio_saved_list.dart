import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/radio_repository.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/connectivity_providers.dart';
import '../../../providers/player_streams.dart' show currentTrackProvider;
import '../../../providers/radio_ops.dart';
import '../../../providers/radio_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/radio_now.dart' show radioOfTrack;
import '../../widgets/show_msg.dart';
import 'radio_actions.dart';
import 'radio_station_row.dart';
import 'radio_station_sheet.dart';

/// The saved stations in the chosen order; [rows] come in the user's own.
List<SavedRadio> sortRadios(List<SavedRadio> rows, SortSpec sort) {
  if (sort.key == SortKey.personal) return rows;
  int name(SavedRadio a, SavedRadio b) => searchFold(a.name).compareTo(searchFold(b.name));
  return [...rows]..sort((a, b) {
    final c = sort.key == SortKey.added ? a.addedAt.compareTo(b.addedAt) : name(a, b);
    return c == 0 ? name(a, b) : (sort.ascending ? c : -c);
  });
}

/// Rows of the saved stations. Only the one playing says what is on air: no
/// other station is contacted (D-1108).
class SavedRadioList extends ConsumerWidget {
  const SavedRadioList({super.key, required this.stations, required this.reorderable});

  final List<SavedRadio> stations;
  final bool reorderable;

  Future<void> _reorder(BuildContext context, WidgetRef ref, int from, int to) async {
    final ids = [for (final r in stations) r.stationId];
    ids.insert(to, ids.removeAt(from));
    try {
      await ref.read(radioOpsProvider).reorder(ids);
    } catch (e, st) {
      // The list reads the DB stream, so the old order stays on screen.
      AppLog.w('reordering saved radios failed', e, st);
      if (context.mounted) showMsg(context, context.l10n.radioReorderFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final track = ref.watch(currentTrackProvider).value;
    final playing = track == null ? null : radioOfTrack(ref, track)?.id;
    final offline = ref.watch(offlineProvider).value == true;
    final onAir = playing == null || offline ? null : ref.watch(onAirProvider).value;
    final list = [for (final r in stations) r.toStation()];
    Widget row(BuildContext context, int i) => Material(
      key: ValueKey('mine_${stations[i].stationId}'),
      color: Colors.transparent,
      child: RadioStationRow(
        station: list[i],
        grows: true,
        onAir: stations[i].stationId == playing ? onAir : null,
        unreachable: stations[i].unreachable,
        onTap: () => playRadioList(context, ref, list, i, l.radioMine),
        onMore: () => RadioStationSheet.show(context, list[i]),
        dragHandle: reorderable
            ? ReorderableDragStartListener(
                index: i,
                // No tooltip on a long press: it would take the finger that waits before dragging.
                child: Tooltip(
                  message: l.radioReorder,
                  triggerMode: TooltipTriggerMode.manual,
                  child: SizedBox.square(
                    dimension: CcDims.gap48,
                    child: Icon(Icons.drag_handle_rounded, color: context.cc.textMuted),
                  ),
                ),
              )
            : null,
      ),
    );
    if (!reorderable) {
      return SliverList.builder(itemCount: stations.length, itemBuilder: row);
    }
    return SliverReorderableList(
      itemCount: stations.length,
      onReorderItem: (from, to) => _reorder(context, ref, from, to),
      // The row in the hand stands out from the others.
      proxyDecorator: (child, _, _) => Material(color: context.cc.surface3, child: child),
      itemBuilder: row,
    );
  }
}
