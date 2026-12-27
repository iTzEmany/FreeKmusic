/// What the episode player shows besides the row in the database: chapters and the links of the description.
library;

/// Most chapters kept per episode, and the longest title.
const kMaxChapters = 200;
const kMaxChapterTitle = 200;

/// Most links and times made tappable in a description.
const kMaxTextMarks = 200;

/// One chapter; [title] is empty when the publisher gave none.
class EpisodeChapter {
  const EpisodeChapter(this.start, [this.title = '']);

  /// Where it begins.
  final Duration start;

  /// Plain text; empty when untitled (the screen numbers it).
  final String title;

  @override
  bool operator ==(Object other) => other is EpisodeChapter && other.start == start && other.title == title;

  @override
  int get hashCode => Object.hash(start, title);

  @override
  String toString() => '$start $title';
}

/// A link of the description: the words it was on and where it goes (http or https).
class EpisodeLink {
  const EpisodeLink(this.text, this.url);

  /// The linked words, as they appear in the plain description.
  final String text;
  final String url;

  @override
  bool operator ==(Object other) => other is EpisodeLink && other.text == text && other.url == url;

  @override
  int get hashCode => Object.hash(text, url);

  @override
  String toString() => '$text <$url>';
}

/// The extras of one episode, ready for the player.
class EpisodeDetails {
  const EpisodeDetails({this.chapters = const [], this.links = const []});

  /// Sorted by start, no two at the same time, none past the end; empty when the episode has none.
  final List<EpisodeChapter> chapters;

  /// To pass to [episodeTextParts] with the episode's description.
  final List<EpisodeLink> links;
}

/// Sorted by start, one per start time (a titled one wins), none past [duration], at most [kMaxChapters].
List<EpisodeChapter> normalizeChapters(Iterable<EpisodeChapter> raw, {Duration? duration}) {
  final byStart = <Duration, EpisodeChapter>{};
  for (final c in raw) {
    if (c.start.isNegative) continue;
    if (duration != null && duration > Duration.zero && c.start >= duration) continue;
    final old = byStart[c.start];
    if (old == null || old.title.isEmpty) byStart[c.start] = c;
  }
  final out = byStart.values.toList()..sort((a, b) => a.start.compareTo(b.start));
  return out.length > kMaxChapters ? out.sublist(0, kMaxChapters) : out;
}

/// The index of the chapter playing at [position] in a normalized list, or -1 before the first one.
int chapterIndexAt(List<EpisodeChapter> chapters, Duration position) =>
    chapters.lastIndexWhere((c) => c.start <= position);

/// A run of the description: plain, a link ([url]) or a time to jump to ([time]).
class EpisodeTextPart {
  const EpisodeTextPart(this.text, {this.url, this.time});

  /// What to show, exactly as in the description.
  final String text;

  /// Set for a link: http or https.
  final String? url;

  /// Set for a timestamp: tapping seeks there.
  final Duration? time;

  @override
  String toString() => url != null ? '[$text](${url!})' : (time != null ? '{$text=$time}' : text);
}

final _bareUrl = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);
final _time = RegExp(r'(?<![\w:.,])(?:(\d{1,2}):([0-5]\d):([0-5]\d)|(\d{1,3}):([0-5]\d))(?![\w:]|[.,]\d)');
const _trailing = '.,;:!?)]»”';

/// Only this much of a description is searched for links and times: it is done while building.
const _maxScanned = 100000;
final _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Cuts the plain description [text] into plain runs, links ([links] and bare addresses) and timestamps
/// (within [duration], when known). The runs joined give [text] back.
List<EpisodeTextPart> episodeTextParts(String text, List<EpisodeLink> links, {Duration? duration}) {
  final marks = <(int, int, String?, Duration?)>[];
  final scanned = text.length > _maxScanned ? text.substring(0, _maxScanned) : text;
  void add(int a, int b, {String? url, Duration? time}) {
    if (marks.length < kMaxTextMarks && marks.every((m) => b <= m.$1 || a >= m.$2)) marks.add((a, b, url, time));
  }

  var from = 0;
  for (final l in links) {
    var at = _wordIndex(scanned, l.text, from);
    if (at < 0) at = _wordIndex(scanned, l.text, 0);
    if (at < 0) continue;
    add(at, at + l.text.length, url: l.url);
    from = at + l.text.length;
  }
  for (final m in _bareUrl.allMatches(scanned)) {
    if (marks.length >= kMaxTextMarks) break;
    // A loop, not an anchored pattern: that is quadratic on a long run of dots.
    var url = m[0]!;
    var end = url.length;
    // A «)» that closes one opened inside the address belongs to it.
    var open = '('.allMatches(url).length - ')'.allMatches(url).length;
    while (end > 0 && _trailing.contains(url[end - 1])) {
      if (url[end - 1] == ')' && open++ >= 0) break;
      end--;
    }
    url = url.substring(0, end);
    add(m.start, m.start + url.length, url: url);
  }
  for (final m in _time.allMatches(scanned)) {
    if (marks.length >= kMaxTextMarks) break;
    final t = m[1] != null
        ? Duration(hours: int.parse(m[1]!), minutes: int.parse(m[2]!), seconds: int.parse(m[3]!))
        : Duration(minutes: int.parse(m[4]!), seconds: int.parse(m[5]!));
    if (duration != null && duration > Duration.zero && t >= duration) continue;
    add(m.start, m.end, time: t);
  }
  marks.sort((a, b) => a.$1.compareTo(b.$1));
  final out = <EpisodeTextPart>[];
  var end = 0;
  for (final (a, b, url, time) in marks) {
    if (a > end) out.add(EpisodeTextPart(text.substring(end, a)));
    out.add(EpisodeTextPart(text.substring(a, b), url: url, time: time));
    end = b;
  }
  if (end < text.length) out.add(EpisodeTextPart(text.substring(end)));
  return out;
}

/// The first place [needle] stands as whole words.
int _wordIndex(String text, String needle, int from) {
  if (needle.isEmpty) return -1;
  for (var at = text.indexOf(needle, from); at >= 0; at = text.indexOf(needle, at + 1)) {
    final end = at + needle.length;
    final before = at > 0 && _wordChar.hasMatch(text[at - 1]) && _wordChar.hasMatch(needle[0]);
    final after = end < text.length && _wordChar.hasMatch(text[end]) && _wordChar.hasMatch(needle[needle.length - 1]);
    if (!before && !after) return at;
  }
  return -1;
}
