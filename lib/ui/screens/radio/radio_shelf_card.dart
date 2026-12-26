import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/radio/radio_station.dart';
import '../../theme/tokens.dart';
import '../../widgets/card_shelf.dart';
import '../../widgets/radio_art.dart';
import 'radio_actions.dart';
import 'radio_labels.dart';
import 'radio_station_sheet.dart';

/// A station on a shelf: picture, name, region (or quality). A tap plays with
/// [list] as the queue; long press or right click opens the details.
ShelfCard radioShelfCard(BuildContext context, WidgetRef ref, List<RadioStation> list, int i, String listName) {
  final s = list[i];
  final line = s.state.isNotEmpty ? s.state : radioQualityLine(s);
  return ShelfCard(
    key: ValueKey('card-${listName}_${s.id}'),
    cover: ExcludeSemantics(child: RadioArt(station: s, size: CcDims.shelfCard, radius: CcDims.rGrid)),
    title: s.name,
    subtitle: line.isEmpty ? null : line,
    onTap: () => playRadioList(context, ref, list, i, listName),
    onMenu: (_) => RadioStationSheet.show(context, s),
  );
}
