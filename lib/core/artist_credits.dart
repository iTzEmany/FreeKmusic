import 'artist_key.dart' show thousandsComma;

/// The library's artist key: the trimmed name, lower-cased as SQLite's `lower()` does (ASCII only).
/// Saved in `artist:` selections and listening rankings: keep it stable.
String creditKey(String name) => name.trim().replaceAllMapped(RegExp('[A-Z]'), (m) => m[0]!.toLowerCase());

/// Real names that hold a separator: never split, even inside a longer credit.
/// Longer spellings first.
const _bandNames = [
  'Crosby, Stills, Nash & Young',
  'Crosby, Stills & Nash & Young',
  'Crosby, Stills & Nash',
  'Emerson, Lake & Palmer',
  'Blood, Sweat & Tears',
  'Peter, Paul and Mary',
  'Peter, Paul & Mary',
  'Earth, Wind & Fire',
  'Tyler, The Creator',
];

final _bands = '(?<![\\p{L}\\p{N}])(?<band>${_bandNames.map(RegExp.escape).join('|')})(?![\\p{L}\\p{N}])';

/// Always a list of people.
final _hard = RegExp('$_bands|\\s*[,;]\\s*|\\s+(?:feat|ft)\\.?\\s+', caseSensitive: false, unicode: true);

/// A list of people or one name («Simon & Garfunkel», «AC/DC»).
final _soft = RegExp('$_bands|\\s*[&/]\\s*', caseSensitive: false, unicode: true);

/// «… & The Bad Seeds», «… & His Orchestra»: a backing band, not another artist.
final _backing = RegExp(r'^(the|his|her) ', caseSensitive: false);

typedef CreditPart = ({String name, String sep});

/// As `splitArtists`, cutting at the matches of [separator] that are not a band name.
List<CreditPart> _cut(String text, RegExp separator) {
  final out = <CreditPart>[];
  var pos = 0;
  void add(int end, String sep) {
    final name = text.substring(pos, end).trim();
    if (name.isNotEmpty) out.add((name: name, sep: sep));
  }

  for (final m in separator.allMatches(text)) {
    if (m.namedGroup('band') != null || thousandsComma.matchAsPrefix(text, m.start) != null) continue;
    add(m.start, m.group(0)!);
    pos = m.end;
  }
  add(text.length, '');
  if (out.isNotEmpty) out[out.length - 1] = (name: out.last.name, sep: '');
  return out;
}

/// The artists of a library credit, with the text that follows each. «&» and «/» cut only when
/// [isArtist] knows one of the pieces. [wholeWhenUnknown]: what happens otherwise to a name that
/// [isArtist] does not know either (true for a credit of the library, false for one from outside).
List<CreditPart> splitCredit(String credit,
    {required bool Function(String name) isArtist, bool wholeWhenUnknown = true}) {
  final out = <CreditPart>[];
  for (final part in _cut(credit, _hard)) {
    final pieces = _cut(part.name, _soft);
    final split = pieces.length > 1 &&
        ((!pieces.any((p) => _backing.hasMatch(p.name)) && pieces.any((p) => isArtist(p.name))) ||
            (!wholeWhenUnknown && !isArtist(part.name)));
    if (!split) {
      out.add(part);
    } else {
      out.addAll(pieces.take(pieces.length - 1));
      out.add((name: pieces.last.name, sep: part.sep));
    }
  }
  return out;
}

/// Splits the credits of a library knowing who is in it: build it from all of them.
/// The last one built is reused while the distinct credits stay the same (every
/// play count write re-reads them).
class LibraryCredits {
  factory LibraryCredits(Iterable<String?> credits) {
    final distinct = {
      for (final c in credits)
        if (c != null && c.trim().isNotEmpty) c,
    };
    final last = _last;
    if (last != null && last._from.length == distinct.length && last._from.containsAll(distinct)) return last;
    return _last = LibraryCredits._(distinct);
  }

  LibraryCredits._(this._from) {
    builds++;
    var doubtful = <String>[];
    for (final c in _from) {
      for (final part in _cut(c, _hard)) {
        _cut(part.name, _soft).length > 1 ? doubtful.add(part.name) : _known.add(creditKey(part.name));
      }
    }
    // A name freed by one split can free another.
    for (var again = true; again;) {
      again = false;
      final left = <String>[];
      for (final name in doubtful) {
        final parts = splitCredit(name, isArtist: _isArtist);
        if (parts.length == 1) {
          left.add(name);
        } else {
          _known.addAll([for (final p in parts) creditKey(p.name)]);
          again = true;
        }
      }
      doubtful = left;
    }
  }

  static LibraryCredits? _last;

  /// How many were really built (for the tests of the reuse).
  static int builds = 0;

  final Set<String> _from;
  final _known = <String>{};
  final _names = <String, List<String>>{};
  bool _isArtist(String name) => _known.contains(creditKey(name));

  /// Who [credit] names, each once; `['']` for an empty one (unknown artist).
  List<String> namesOf(String? credit) => _names[credit ?? ''] ??= _namesOf(credit);

  List<String> _namesOf(String? credit) {
    final seen = <String>{};
    final names = [
      for (final p in splitCredit(credit ?? '', isArtist: _isArtist))
        if (seen.add(creditKey(p.name))) p.name,
    ];
    return names.isEmpty ? [(credit ?? '').trim()] : names;
  }
}
