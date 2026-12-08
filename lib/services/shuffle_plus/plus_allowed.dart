import 'shuffle_plus_controller.dart';
import '../../core/audio/queue_id.dart';

/// Why Shuffle+ is not suggesting right now (null: it is, or it is off).
enum ShufflePlusBlock { jam, shortList, noTool, metered, stopped, online, radio }

/// Null when the shuffle button may reach Shuffle+, else why not (R-25).
/// An empty queue allows it: nothing plays yet and the Home picks the mode before Play.
/// noTool / metered / stopped do not count: Shuffle+ stays chosen and waits.
ShufflePlusBlock? plusAllowed({
  required List<int> queueIds,
  required bool jam,
  required bool radio,
  required int localCount,
}) {
  if (jam) {
    return ShufflePlusBlock.jam;
  }
  if (radio) {
    return ShufflePlusBlock.radio;
  }
  if (queueIds.isEmpty) {
    return null;
  }
  // Online songs seed Shuffle+ like library ones (an album or playlist page, R-18):
  // only a short all-online list (a search pick) stays blocked.
  final enough = localCount + queueIds.where((i) => QueueId(i).isOnline).length >=
      ShufflePlusController.minSourceSize;
  if (!enough && queueIds.every((i) => QueueId(i).isOnline)) {
    return ShufflePlusBlock.online;
  }
  if (!enough) {
    return ShufflePlusBlock.shortList;
  }
  return null;
}
