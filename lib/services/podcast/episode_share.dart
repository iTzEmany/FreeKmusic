import '../../data/repositories/track_kinds.dart' show isHttpAddress;
import '../stream/stream_key.dart' show ytIdRe;

/// Text to share for an episode: «title · podcast» and an address. A YouTube Music episode (`source` 1) shares its
/// `music.youtube.com` page, built from [key] (`youtube:<id>` or the bare id); else the feed's page [link] when it is
/// http(s); else the audio address.
String episodeShareText({
  required String title,
  required String podcast,
  String? link,
  required String audioUrl,
  int source = 0,
  String? key,
}) {
  final id = key?.replaceFirst('youtube:', '');
  final where = source == 1 && id != null && ytIdRe.hasMatch(id)
      ? 'https://music.youtube.com/watch?v=$id'
      : link != null && isHttpAddress(link.trim())
      ? link.trim()
      : audioUrl;
  return '$title · $podcast\n$where';
}
