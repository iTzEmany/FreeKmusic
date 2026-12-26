import 'package:codecore/core/platform.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/ui/screens/settings/registry/settings_keywords.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';
import 'package:codecore/ui/screens/settings/registry/settings_search.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _android = SettingsContext(android: true, desktop: false, full: true);
const _desktop = SettingsContext(android: false, desktop: true, full: true);
const _langs = ['it', 'en', 'de', 'es', 'fr', 'pt'];

final _it = l10nFor('it');

List<SettingsHit> _search(String q, {SettingsContext ctx = _android, AppLocalizations? l}) =>
    searchSettings(q, settingsEntries, l ?? _it, ctx);

Set<String> _ids(String q, {SettingsContext ctx = _android}) => {for (final h in _search(q, ctx: ctx)) h.id};

void main() {
  // The title of the desktop-only rows may depend on the platform.
  setUp(() => debugIsDesktopOverride = false);
  tearDown(() => debugIsDesktopOverride = null);

  test('every registry entry has keywords, and no key is left over', () {
    expect(settingsKeywords.keys.toSet(), {for (final e in settingsEntries) e.id});
  });

  for (final lang in _langs) {
    test('$lang: every synonym finds its entry', () {
      final l = l10nFor(lang);
      final missed = <String>[];
      void check(String id, String words, SettingsContext ctx) {
        for (final word in words.split(' ')) {
          if (!_search(word, ctx: ctx, l: l).any((h) => h.id == id)) missed.add('$id: $word');
        }
      }

      for (final e in settingsEntries) {
        check(e.id, settingsKeywords[e.id]!(l), e.visibleIn(_android) ? _android : _desktop);
      }
      for (final x in settingsSearchExtras) {
        check(x.id, x.keywords(l), _android);
      }
      expect(missed, isEmpty);
    });

    test('$lang: every proposed word finds something', () {
      final l = l10nFor(lang);
      for (final word in settingsSearchTries(l)) {
        expect(_search(word, l: l), isNotEmpty, reason: word);
      }
    });
  }

  test('the examples of the mockup', () {
    expect(_ids('cuffie'), {'R15', 'R16'});
    expect(_ids('caratteri'), {'A8'});
    expect(_ids('giga'), {'N1', 'N2', 'N3', 'N4', 'N5', 'Memory'});
    debugIsDesktopOverride = true;
    expect(_ids('pc', ctx: _desktop), {'I1', 'S1'});
    expect(_search('televisore'), isEmpty);
  });

  test('entries of another platform or flavour are not found', () {
    expect(_search('cuffie', ctx: _desktop), isEmpty);
    expect(_ids('yt-dlp'), contains('O15'));
    const lite = SettingsContext(android: true, desktop: false, full: false);
    expect(_ids('yt-dlp', ctx: lite), isNot(contains('O15')));
  });

  test('every word must match, case, accents and symbols ignored', () {
    expect(_ids('MODALITA, scura'), {'A1'});
    expect(_ids('scura televisore'), isEmpty);
    expect(_search('  + '), isEmpty);
  });

  SettingsEntry entry(String id, String title) => SettingsEntry(
    id: id,
    page: SettingsPage.appearance,
    section: SettingsSection.motion,
    title: (_) => title,
    builder: (_) => const SizedBox(),
  );

  test('title word 4, inside the title 3, synonym 2, page 1; then the order of the list', () {
    // «ret» starts a word, is inside one, or only in the page or panel title.
    final list = [entry('x', 'Muro'), entry('y', 'Parete'), entry('z', 'Rete'), entry('w', 'Reti')];
    final hits = searchSettings('ret', list, _it, _android);
    expect([for (final h in hits) (h.id, h.score)], [('z', 4), ('w', 4), ('y', 3)]);
    expect(searchSettings('aspetto', list, _it, _android).map((h) => h.score), everyElement(1));
    expect(_search('scuro').single.score, 2);
    // One or two letters count only at the start of a word.
    expect(searchSettings('et', list, _it, _android), isEmpty);
  });

  test('highlight ranges, merged; none when folding changes the length', () {
    final hit = searchSettings('tem ema', [entry('x', 'Tema')], _it, _android).single;
    expect(hit.marks, [(0, 4)]);
    expect(searchSettings('gross', [entry('y', 'Größe')], _it, _android).single.marks, isNull);
    expect(_search('scuro').single.marks, isEmpty);
  });

  test('items outside the registry say where they are changed', () {
    final hit = _search('traslitterazione').single;
    expect(hit.page, isNull);
    expect(hit.extra!.changedFrom(_it), 'Si cambia da: Testo');
    expect(_search('registro').firstWhere((h) => h.id == 'Log').extra!.changedFrom(_it), isNull);
    expect(_ids('velocità'), contains('PlaybackSpeed'));
    expect(_ids('ordine'), contains('LibrarySort'));
  });

  test('the fields are read once per language, not at every key', () {
    var reads = 0;
    final list = [
      SettingsEntry(
        id: 'x',
        page: SettingsPage.appearance,
        section: SettingsSection.motion,
        title: (_) {
          reads++;
          return 'Tema';
        },
        builder: (_) => const SizedBox(),
      ),
    ];
    for (final q in ['t', 'te', 'tem']) {
      searchSettings(q, list, _it, _android);
    }
    expect(reads, 1);
    searchSettings('t', list, l10nFor('en'), _android);
    expect(reads, 2);
  });
}
