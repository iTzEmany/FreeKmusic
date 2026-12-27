/// The parts of a feed item the episode player needs: chapters, chapter file, description links.
/// Specs: Podlove Simple Chapters https://podlove.org/simple-chapters/ (`psc:chapter start title`, start in
/// Normal Play Time: `ss`, `mm:ss`, `hh:mm:ss`, each with optional `.fff`); Podcast Namespace
/// https://podcasting2.org/docs/podcast-namespace/tags/chapters (`podcast:chapters url type`) and the JSON
/// format https://github.com/Podcastindex-org/podcast-namespace/blob/main/docs/examples/chapters/jsonChapters.md
/// (`application/json+chapters`: `chapters[].startTime` seconds, `title`, `toc:false` = hidden).
/// Everything here is hostile input: nothing throws, sizes and counts are capped.
library;

import 'dart:convert';

import 'package:xml/xml.dart';

import '../../core/podcast/episode_details.dart';
import '../../core/text_utils.dart';
import '../../data/repositories/track_kinds.dart' show isHttpAddress;

const kMaxLinks = 30;
const _maxUrl = 2048;

/// Only this much of a description is searched for links.
const _maxHtml = 100000;

final _tag = RegExp(r'<[^>]*>');
final _breaks = RegExp(r'<\s*(?:br\s*/?|/p|/div|/li)\s*>', caseSensitive: false);

/// Plain text: tags out (breaks become newlines), entities decoded, blank runs collapsed. Null for nothing.
String? plainText(String? html) {
  if (html == null) return null;
  var s = html.replaceAll(_breaks, '\n').replaceAll(_tag, '');
  s = htmlUnescape(s).replaceAll('&nbsp;', ' ').replaceAll('\u00a0', ' ');
  s = s.replaceAll(RegExp(r'[ \t]+'), ' ').replaceAll(RegExp(r' ?\n ?'), '\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  return s.isEmpty ? null : s;
}

bool isWebAddress(String u) =>
    u.length <= _maxUrl && !RegExp(r'\s').hasMatch(u) && isHttpAddress(u) && (Uri.tryParse(u)?.host.isNotEmpty ?? false);

String _cut(String s, int max) {
  if (s.length <= max) return s;
  final end = s.codeUnitAt(max - 1) & 0xFC00 == 0xD800 ? max - 1 : max;
  return s.substring(0, end);
}

String _title(String? raw) => _cut((plainText(raw) ?? '').replaceAll('\n', ' '), kMaxChapterTitle);

/// The inline `psc:chapters` of [item], normalized (the duration is applied when read).
List<EpisodeChapter> pscChapters(XmlElement item, Duration? Function(String?) parseTime) {
  final block = item.getElement('psc:chapters');
  if (block == null) return const [];
  final out = <EpisodeChapter>[];
  for (final c in block.findElements('psc:chapter').take(kMaxChapters * 5)) {
    final start = parseTime(c.getAttribute('start'));
    if (start != null) out.add(EpisodeChapter(start, _title(c.getAttribute('title'))));
  }
  return normalizeChapters(out);
}

/// The address of the item's `podcast:chapters` JSON file, only http(s).
String? chaptersAddress(XmlElement item) {
  for (final e in item.findElements('podcast:chapters')) {
    final url = e.getAttribute('url')?.trim() ?? '';
    final type = e.getAttribute('type')?.toLowerCase() ?? '';
    if ((type.isEmpty || type.contains('json')) && isWebAddress(url)) return url;
  }
  return null;
}

/// The chapters of a JSON chapters file, normalized. Throws [FormatException] when it is not one.
List<EpisodeChapter> parseJsonChapters(String text) {
  final doc = jsonDecode(text);
  if (doc is! Map || doc['chapters'] is! List) throw const FormatException('not a chapters file');
  final out = <EpisodeChapter>[];
  for (final c in (doc['chapters'] as List).take(kMaxChapters * 5)) {
    if (c is! Map || c['toc'] == false) continue;
    final s = c['startTime'];
    if (s is! num || !s.isFinite || s < 0 || s > 1e7) continue;
    final title = c['title'];
    out.add(EpisodeChapter(Duration(milliseconds: (s * 1000).round()), _title(title is String ? title : null)));
  }
  return normalizeChapters(out);
}

// Bounded repeats: unclosed tags in a hostile description must not make the search quadratic.
final _anchor = RegExp(
    r'''<a\s[^<>]{0,1000}?href\s*=\s*(?:"([^"<>]{0,2048})"|'([^'<>]{0,2048})')[^<>]{0,1000}>([\s\S]{0,500}?)</a\s*>''',
    caseSensitive: false);

/// The `<a href>` of the descriptions as (text, address). Images (tracking pixels) are never kept:
/// a link with no words is dropped.
List<EpisodeLink> descriptionLinks(Iterable<String?> htmls) {
  final out = <EpisodeLink>{};
  for (final html in htmls) {
    if (html == null) continue;
    for (final m in _anchor.allMatches(_cut(html, _maxHtml))) {
      final url = htmlUnescape((m[1] ?? m[2])!).trim();
      final mail = url.toLowerCase().startsWith('mailto:') && url.length > 7 && url.length <= _maxUrl && !url.contains(RegExp(r'\s'));
      if (!mail && !isWebAddress(url)) continue;
      final text = _cut(plainText(m[3]) ?? '', 200).trim();
      if (text.isEmpty) continue;
      out.add(EpisodeLink(text, url));
      if (out.length >= kMaxLinks) return out.toList();
    }
  }
  return out.toList();
}
