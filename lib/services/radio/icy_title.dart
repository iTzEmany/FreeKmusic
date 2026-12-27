/// Turns the raw «now playing» text of a stream (ICY `StreamTitle`) into
/// something to show, or null when there is nothing worth showing.
///
/// Some publishers send `a~b~c~year~…`: the first two non-empty fields are
/// joined, since the order of artist and title cannot be guessed. A title that
/// is empty or only repeats the station's name is no information.
String? cleanIcyTitle(String? raw, String stationName) {
  var text = raw?.trim() ?? '';
  if (text.contains('~')) {
    final fields = [
      for (final f in text.split('~'))
        if (f.trim().isNotEmpty) f.trim(),
    ];
    text = fields.take(2).join(', ');
  }
  if (text.isEmpty) return null;
  if (text.toLowerCase() == stationName.trim().toLowerCase()) return null;
  return text;
}

/// [artist] is empty when the text has no separator; [doubtful] means the split may be wrong, so ask
/// the user which result to take.
typedef IcySong = ({String artist, String title, bool doubtful});

final _separator = RegExp(r'\s+[-–—|/]\s+');
/// A separator with nothing on one side.
final _dangling = RegExp(r'^[-–—|/]+(\s+|$)|\s+[-–—|/]+$');
final _advert = RegExp(
    r'pubblicit[aà]|publicit[eé]|publicidad|werbung|advertisement|\badbreak\b|\bad break\b|^spot$|^https?://|^www\.',
    caseSensitive: false);
final _mojibake = RegExp('\u00c3[\u0080-\u00bf]|\u00e2\u20ac|\u00c2[\u0080-\u00bf]|\ufffd');

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// Splits an «on air» text (as [cleanIcyTitle] gives it) into artist and title, in the usual
/// `Artist - Title` order. Null when it names no song: empty, the station's name, an advert.
IcySong? splitIcyTitle(String? raw, String stationName) {
  final text = (raw?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '').replaceAll(_dangling, '').trim();
  final station = _key(stationName);
  if (_key(text).isEmpty || _key(text) == station || _advert.hasMatch(text)) return null;
  final parts = [
    for (final f in text.split(_separator))
      if (f.trim().isNotEmpty) f.trim(),
  ];
  // «Artist - Title - Station» (or the station first).
  if (parts.length > 1 && station.isNotEmpty) {
    if (_key(parts.last) == station) {
      parts.removeLast();
    } else if (_key(parts.first) == station) {
      parts.removeAt(0);
    }
  }
  if (parts.isEmpty) return null;
  final shouting = text == text.toUpperCase() && text != text.toLowerCase();
  return (
    artist: parts.length > 1 ? parts.first : '',
    title: parts.length > 1 ? parts.skip(1).join(' - ') : parts.first,
    doubtful: parts.length != 2 || shouting || _mojibake.hasMatch(text),
  );
}
