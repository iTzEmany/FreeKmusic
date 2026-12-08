import '../online/search/karaoke_filter.dart' show isKaraokeTitle;
import 'jam_models.dart' show JamItem;

/// The video of a Jam item: only a streamed YouTube karaoke one; a library or downloaded item never has one (D-636).
/// shortcut: YouTube Music shares the `youtube:` key, so a YTM «… karaoke» counts too, as for the player (D-646).
String? jamKaraokeVideoId(JamItem item) =>
    item.selfFetchable && isKaraokeTitle(item.title) ? item.videoId : null;
