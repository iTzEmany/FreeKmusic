// Fase 261.4: the orders by screen in «Sincronizza», with a new and with a 1.9.2 device.
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/data/settings/list_sorts.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:flutter_test/flutter_test.dart';

List<SettingChange> _plan(AppSettings mine, Map<String, Object> theirs) =>
    planSettings(syncedSettings(mine), parseSyncedSettings(theirs));

List<String> _keys(List<SettingChange> plan) => [for (final c in plan) c.key];

/// What a 1.9.2 sends: the pair, no map.
Map<String, Object> _old(AppSettings s) => {...syncedSettings(s)}..remove('listSorts');

void main() {
  const a = AppSettings(librarySort: 'added', listSorts: {'albums': 'year:desc', 'tracks': 'plays:desc'});
  const b = AppSettings(librarySort: 'alpha', librarySortAscending: false);

  test('new and new: one row, merged by screen, empty afterwards in both directions', () {
    final plan = _plan(b, syncedSettings(a));
    expect(_keys(plan), ['listSorts']);
    final after = applySettings(b, plan);
    for (final s in ListScreen.values) {
      expect(listSortOf(after, s), listSortOf(a, s), reason: s.name);
    }
    expect((after.librarySort, after.librarySortAscending), ('alpha', false));
    expect(_plan(after, syncedSettings(a)), isEmpty);
    expect(_plan(a, syncedSettings(after)), isEmpty);
  });

  test('a received map with fewer screens leaves the others and does not come back', () {
    const fewer = AppSettings(librarySort: 'added');
    const mine = AppSettings(listSorts: {'tracks': 'year:asc'});
    final after = applySettings(mine, _plan(mine, syncedSettings(fewer)));
    expect(after.listSorts['tracks'], 'year:asc');
    expect(listSortOf(after, ListScreen.albums).encode(), 'added:desc');
    expect(_plan(after, syncedSettings(fewer)), isEmpty);
    // The other way round only the extra screen is left to offer.
    final back = applySettings(fewer, _plan(fewer, syncedSettings(after)));
    expect(back.listSorts['tracks'], 'year:asc');
    expect(_plan(after, syncedSettings(back)), isEmpty);
    expect(_plan(back, syncedSettings(after)), isEmpty);
  });

  test('a screen not saved here and received at its default is no difference', () {
    const theirs = AppSettings(listSorts: {'tracks': 'personal:asc'});
    expect(_plan(const AppSettings(), syncedSettings(theirs)), isEmpty);
  });

  test('from 1.9.2 the pair counts for the three; to 1.9.2 the pair is there', () {
    final plan = _plan(a, _old(b));
    expect(_keys(plan), ['librarySort', 'librarySortAscending']);
    final after = applySettings(a, plan);
    for (final s in kLibrarySortScreens) {
      expect(listSortOf(after, s).encode(), 'title:desc', reason: s.name);
    }
    expect(after.listSorts['tracks'], 'plays:desc');
    expect(_plan(after, _old(b)), isEmpty);
    // What a 1.9.2 takes: the two keys it knows.
    final sent = syncedSettings(withListSort(a, ListScreen.artists, const SortSpec(SortKey.plays, false)));
    expect((sent['librarySort'], sent['librarySortAscending']), ('plays', false));
  });

  test('a ruined, huge or wrongly typed text never throws and changes nothing by itself', () {
    for (final bad in <Object>[
      '{broken',
      '[]',
      '{"albums":5,"shelves":"title:asc","genres":"year:asc"}',
      '{"albums":"${'x' * 100000}"}',
      '[' * 100000,
      7,
      true,
      {'albums': 'title:asc'},
    ]) {
      expect(parseSyncedSettings({'listSorts': bad}), isEmpty, reason: '$bad'.substring(0, 1));
      expect(applySettings(b, [SettingChange('listSorts', null, bad)]).listSorts, isEmpty);
      // Read as an old device: its pair still counts.
      expect(_keys(_plan(a, {..._old(b), 'listSorts': bad})), ['librarySort', 'librarySortAscending']);
    }
  });

  test('an unknown entry is left out alone', () {
    final plan = _plan(b, {'listSorts': '{"albums":"year:desc","genres":"mood:asc","shelves":"title:asc"}'});
    expect(applySettings(b, plan).listSorts, {'albums': 'year:desc'});
  });
}
