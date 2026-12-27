const _prefix = 'addto:';
final _id = RegExp(r'^[1-9][0-9]*$');

/// The download tag that asks for the song to join every playlist in
/// [playlistIds] once it is a library track (`addto:3,7`).
String addToPlaylistTag(List<int> playlistIds) => '$_prefix${playlistIds.join(',')}';

/// The playlists of an `addto:` tag; empty for any other tag or a malformed one.
List<int> parseAddToPlaylistTag(String? tag) {
  if (tag == null || !tag.startsWith(_prefix)) return const [];
  final parts = tag.substring(_prefix.length).split(',');
  // Only positive decimal ids; a tag with anything else is not ours.
  if (!parts.every(_id.hasMatch)) return const [];
  return {for (final s in parts) int.parse(s)}.toList();
}
