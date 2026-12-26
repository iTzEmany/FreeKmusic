import '../../../../core/text_utils.dart';
import '../../../../l10n/app_localizations.dart';
import 'settings_entry.dart';
import 'settings_keywords.dart';
import 'settings_titles.dart';

/// A thing the search finds that is no registry entry: a card of the index, or a setting that is
/// changed outside the settings. Never in the pages.
class SettingsSearchExtra {
  const SettingsSearchExtra({required this.id, required this.title, required this.keywords, this.where});

  final String id;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) keywords;

  /// Where it is changed; null: it has a screen of its own.
  final String Function(AppLocalizations)? where;

  String? changedFrom(AppLocalizations l) => where == null ? null : l.settingsSearchChangedFrom(where!(l));
}

final List<SettingsSearchExtra> settingsSearchExtras = [
  SettingsSearchExtra(id: 'Memory', title: (l) => l.navMemory, keywords: (l) => l.settingsKwMemory),
  SettingsSearchExtra(id: 'Log', title: (l) => l.activityLog, keywords: (l) => l.settingsKwLog),
  SettingsSearchExtra(
    id: 'Romanization',
    title: (l) => l.romanization,
    keywords: (l) => l.settingsKwRomanization,
    where: (l) => l.lyrics,
  ),
  SettingsSearchExtra(
    id: 'PlaybackSpeed',
    title: (l) => l.playbackSpeed,
    keywords: (l) => l.settingsKwPlaybackSpeed,
    where: (l) => l.settingsSecPlayer,
  ),
  SettingsSearchExtra(
    id: 'LibrarySort',
    title: (l) => l.sortBy,
    keywords: (l) => l.settingsKwLibrarySort,
    where: (l) => l.navLibrary,
  ),
];

/// The words proposed when nothing is found. Some settings exist on one platform only: show a
/// word only if [searchSettings] finds something for it.
List<String> settingsSearchTries(AppLocalizations l) => [
  l.settingsSearchTry1,
  l.settingsSearchTry2,
  l.settingsSearchTry3,
];

/// One result: exactly one of [entry] and [extra] is set.
class SettingsHit {
  const SettingsHit._(this.entry, this.extra, this.title, this.score, this.marks, this.foundAs);

  final SettingsEntry? entry;
  final SettingsSearchExtra? extra;
  final String title;
  final int score;

  /// The ranges of [title] to highlight, sorted and apart; null when folding changes the length of
  /// the title, so no letter can be placed: show it whole.
  final List<(int, int)>? marks;

  /// The synonym that matched when the title does not say why it is here.
  final String? foundAs;

  String get id => entry?.id ?? extra!.id;
  SettingsPage? get page => entry?.page;
  SettingsAdvanced? get advanced => entry?.advanced;
}

final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// «wi-fi» and «wi fi» are the one word of the synonyms, not two that find nothing.
final _wifi = RegExp(r'\bwi[\s-]+fi\b');

List<String> _words(String folded) => [
  for (final w in folded.split(_separators))
    if (w.isNotEmpty) w,
];

/// A folded text with its words.
class _Field {
  _Field(String raw) : text = searchFold(raw) {
    words = _words(text);
  }

  final String text;
  late final List<String> words;

  bool startsWord(String term) => words.any((w) => w.startsWith(term));

  /// Terms of 1-2 letters count only at the start of a word.
  bool matches(String term) => term.length >= 3 ? text.contains(term) : startsWord(term);
}

class _Doc {
  _Doc(this.entry, this.extra, this.title, this.synonyms, String where)
    : name = _Field(title),
      keywords = _Field(synonyms),
      where = _Field(where);

  final SettingsEntry? entry;
  final SettingsSearchExtra? extra;
  final String title;
  final String synonyms;
  final _Field name;
  final _Field keywords;

  /// Page, panel, «Altre opzioni» screen; subtitles are not in the model.
  final _Field where;

  int score(String term) {
    if (name.startsWord(term)) return 4;
    if (term.length >= 3 && name.text.contains(term)) return 3;
    if (keywords.matches(term)) return 2;
    return where.matches(term) ? 1 : 0;
  }

  String? foundAs(List<String> terms) {
    for (final t in terms) {
      if (score(t) != 2) continue;
      return synonyms.split(' ').firstWhere((w) => _Field(w).matches(t), orElse: () => t);
    }
    return null;
  }

  List<(int, int)>? marks(List<String> terms) {
    if (name.text.length != title.length) return null;
    final found = <(int, int)>[
      for (final t in terms)
        for (var k = name.text.indexOf(t); k >= 0; k = name.text.indexOf(t, k + t.length))
          // As they match: 1-2 letters only at the start of a word.
          if (t.length >= 3 || k == 0 || _separators.hasMatch(name.text[k - 1])) (k, k + t.length),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final apart = <(int, int)>[];
    for (final (start, end) in found) {
      if (apart.isNotEmpty && start <= apart.last.$2) {
        if (end > apart.last.$2) apart.last = (apart.last.$1, end);
      } else {
        apart.add((start, end));
      }
    }
    return apart;
  }
}

// The folded fields, made once per list of entries and language, not at every key typed.
final _index = Expando<Map<String, List<_Doc>>>();

List<_Doc> _build(List<SettingsEntry> entries, AppLocalizations l) {
  String where(SettingsEntry e) {
    final panel = [
      for (final other in entries)
        if (other.page == e.page && other.section == e.section) other,
    ];
    return [
      settingsPageTitle(l, e.page),
      settingsSectionTitle(l, e.section, panel) ?? '',
      if (e.advanced != null) settingsAdvancedTitle(l, e.advanced!),
    ].join('\n');
  }

  return [
    for (final e in entries) _Doc(e, null, e.title(l), settingsKeywords[e.id]?.call(l) ?? '', where(e)),
    for (final x in settingsSearchExtras) _Doc(null, x, x.title(l), x.keywords(l), ''),
  ];
}

/// What [q] finds among [entries] visible in [ctx] and among [settingsSearchExtras]: every word of
/// [q] must match something. Best score first, then the order of the registry.
List<SettingsHit> searchSettings(String q, List<SettingsEntry> entries, AppLocalizations l, SettingsContext ctx) {
  final terms = _words(searchFold(q).replaceAll(_wifi, 'wifi'));
  if (terms.isEmpty) return const [];
  final docs = (_index[entries] ??= {})[l.localeName] ??= _build(entries, l);
  final hits = <(int, SettingsHit)>[];
  for (var i = 0; i < docs.length; i++) {
    final d = docs[i];
    if (d.entry != null && !d.entry!.visibleIn(ctx)) continue;
    var total = 0;
    for (final t in terms) {
      final s = d.score(t);
      if (s == 0) {
        total = 0;
        break;
      }
      total += s;
    }
    if (total > 0) hits.add((i, SettingsHit._(d.entry, d.extra, d.title, total, d.marks(terms), d.foundAs(terms))));
  }
  hits.sort((a, b) => a.$2.score != b.$2.score ? b.$2.score - a.$2.score : a.$1 - b.$1);
  return [for (final (_, hit) in hits) hit];
}
