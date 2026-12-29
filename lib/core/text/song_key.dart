import '../artist_key.dart';

final _remasterTail = RegExp(
  r'\s+[-–]\s+(\d{4}\s+)?(digital\s+)?remaster(ed)?\b.*$',
  caseSensitive: false,
);
final _remasterGroup = RegExp(
  r'[\(\[][^\)\]]*remaster[^\)\]]*[\)\]]',
  caseSensitive: false,
);
final _featGroup = RegExp(
  r'[\(\[]\s*(feat|ft|featuring|with)\b[^\)\]]*[\)\]]',
  caseSensitive: false,
);
final _featTail = RegExp(r'\s+[-–]\s+(feat|ft)\b.*$', caseSensitive: false);
final _editGroup = RegExp(
  r'[\(\[]\s*(radio edit|single version|album version|mono|stereo|explicit|remastered)\s*[\)\]]',
  caseSensitive: false,
);
final _editTail = RegExp(
  r'\s+[-–]\s+(radio edit|single version|album version|mono|stereo|mono version|stereo version)\s*$',
  caseSensitive: false,
);
// Edition wrappers of the same recording («Deluxe Edition», «40th Anniversary»,
// «Album Version»): stripped only when every word of the group is an edition
// word, so «Spanish Edition», «Taylor's Version» or «Piano Version» stay.
final _editionGroup = RegExp(r'[\(\[]([^\)\]]*)[\)\]]');
final _editionTail = RegExp(r'\s+[-–]\s+([^-–]*)$');
final _wordSplit = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _numberWord = RegExp(r'^\d+(st|nd|rd|th)?$');
const _editionOnly = {
  'deluxe',
  'expanded',
  'anniversary',
  'remaster',
  'remastered',
  'edition',
  'special',
  'bonus',
};

bool _isEdition(String inner) {
  final w = [
    for (final x in inner.toLowerCase().split(_wordSplit))
      if (x.isNotEmpty) x,
  ];
  var real = false;
  for (var i = 0; i < w.length; i++) {
    if (_editionOnly.contains(w[i])) {
      real = true;
    } else if (w[i] == 'album' && i + 1 < w.length && w[i + 1] == 'version') {
      real = true;
      i++;
    } else if (w[i] != 'the' && !_numberWord.hasMatch(w[i])) {
      return false;
    }
  }
  return real;
}

String _dropEdition(String s, RegExp re) =>
    s.replaceAllMapped(re, (m) => _isEdition(m[1]!) ? ' ' : m[0]!);

// Version markers count only inside brackets or after a dash («(Remix)», «[Acoustic]», «- Live»).
final _markerZone = RegExp(r'[\(\[]([^\)\]]*)[\)\]]|\s[-–]\s(.*)$');
// «Radio Edit» / «Edit» are the same song; «mix» and «remix» are one family (a rework).
final _versionWord = RegExp(
  r'\b(live|remix|mix|acoustic|demo|instrumental|karaoke|unplugged|session|extended)\b',
  caseSensitive: false,
);

/// The version markers of [title], lower case («mix» counts as «remix»).
Set<String> mixMarkers(String title) => {
  for (final z in _markerZone.allMatches(title))
    for (final m in _versionWord.allMatches(z[1] ?? z[2] ?? '')) m[0]!.toLowerCase().replaceFirst(RegExp('^mix\$'), 'remix'),
};

/// True when [a] and [b] carry different mix / version markers (live, remix, acoustic...)
/// in brackets or after a dash: the same title can then be another recording. A remaster
/// year, «radio edit» or a word in the title («Cover Me») is not one.
bool mixDiffers(String a, String b) {
  final x = mixMarkers(a), y = mixMarkers(b);
  return x.length != y.length || !x.containsAll(y);
}

/// [matchKey] of a title without the qualifiers that do not change the
/// recording (remaster year, feat., radio edit). `live`, `remix`... are kept.
/// With [edition] the edition wrappers go too (deluxe, anniversary...): the
/// key for «do I already own this song», not for ranking search results.
/// In-memory only: never persisted.
String songKey(String title, {bool edition = false}) {
  // The cap keeps the regexes cheap on an unclosed «(» in a huge title.
  final t = edition && title.length > 500 ? title.substring(0, 500) : title;
  final s = edition
      ? _dropEdition(_dropEdition(t, _editionGroup), _editionTail)
      : t;
  final key = matchKey(
    s
        .replaceAll(_remasterGroup, ' ')
        .replaceAll(_featGroup, ' ')
        .replaceAll(_editGroup, ' ')
        .replaceAll(_remasterTail, '')
        .replaceAll(_featTail, '')
        .replaceAll(_editTail, ''),
  );
  return edition && key.isEmpty ? t.trim().toLowerCase() : key;
}
