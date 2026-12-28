// Fase 261.3: the order of each screen, taken over from the one `librarySort` of 1.9.2.
import 'package:codecore/data/settings/list_sorts.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/list_sort_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/backup/backup_service.dart' show applySettingsJson, settingsToJson;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_fixture.dart' show loadPrefsFixture;

Future<(ProviderContainer, SharedPreferences)> _open(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore(p))]);
  addTearDown(c.dispose);
  return (c, p);
}

Map<ListScreen, String> _all(ProviderContainer c) =>
    {for (final s in ListScreen.values) s: c.read(listSortProvider(s)).encode()};

Future<void> _set(ProviderContainer c, ListScreen screen, SortKey key, bool ascending) async {
  c.read(listSortProvider(screen).notifier).set(SortSpec(key, ascending));
  await c.read(settingsProvider.notifier).flush();
}

(String, String, String) _three(ProviderContainer c) {
  final a = _all(c);
  return (a[ListScreen.playlists]!, a[ListScreen.albums]!, a[ListScreen.artists]!);
}

Map<String, Object> _snapshot(SharedPreferences p) => {for (final k in p.getKeys()) k: '${p.get(k)}'};

void main() {
  for (final android in [false, true]) {
    test('1.9.0 preferences${android ? ' (Android)' : ''}: every screen shows the order of before, nothing is written', () async {
      final fixture = {
        for (final e in loadPrefsFixture(android: android).entries) e.key.replaceFirst('flutter.', ''): e.value,
      };
      final (c, p) = await _open(fixture);
      final before = _snapshot(p);
      expect(_all(c), {
        ListScreen.playlists: 'title:asc',
        ListScreen.albums: 'title:asc',
        ListScreen.artists: 'title:asc',
        ListScreen.tracks: 'personal:asc',
        ListScreen.downloaded: 'personal:asc',
        ListScreen.genre: 'personal:asc',
        ListScreen.artistTracks: 'plays:desc',
        // 264.3: nothing saved means last hearted first.
        ListScreen.favorites: 'favorited:desc',
        ListScreen.followed: 'title:asc',
        ListScreen.genres: 'trackCount:desc',
        ListScreen.podcasts: 'title:asc',
        ListScreen.likedEpisodes: 'favorited:desc',
        ListScreen.radios: 'personal:asc',
      });
      await c.read(settingsProvider.notifier).flush();
      expect(_snapshot(p), before);
    });
  }

  test('a criterion a screen does not have shows as today: name A-Z', () async {
    Future<(String, String, String)> read(String sort, bool? ascending) async {
      final (c, _) = await _open({'librarySort': sort, 'librarySortAscending': ?ascending});
      return _three(c);
    }

    // 1.9.2 sorts the artists by name, in the saved direction, under «Artista».
    expect(await read('artist', false), ('title:asc', 'artist:desc', 'title:desc'));
    expect(await read('year', null), ('title:asc', 'year:asc', 'title:asc'));
    // Today's Artisti tab has no track count, though the new sheet will.
    expect(await read('trackCount', false), ('trackCount:desc', 'trackCount:desc', 'title:asc'));
    expect(await read('nonsense', null), ('recent:desc', 'recent:desc', 'recent:desc'));
    expect(await read('plays', true), ('plays:asc', 'plays:asc', 'plays:asc'));
  });

  test('changing the albums leaves playlists and artists; the old pair follows; it survives a restart', () async {
    final (c, p) = await _open({'librarySort': 'added'});
    await _set(c, ListScreen.albums, SortKey.title, false);
    expect(_three(c), ('added:desc', 'title:desc', 'added:desc'));
    expect((p.getString('librarySort'), p.getBool('librarySortAscending')), ('alpha', false));

    await _set(c, ListScreen.playlists, SortKey.plays, false);
    expect(_three(c), ('plays:desc', 'title:desc', 'added:desc'));
    expect(p.getString('librarySort'), 'plays');

    final again = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore(p))]);
    addTearDown(again.dispose);
    expect(_three(again), ('plays:desc', 'title:desc', 'added:desc'));
  });

  test('«numero di album» is not written to the old pair, and still pins the other two', () async {
    final (c, p) = await _open({'librarySort': 'added', 'librarySortAscending': true});
    await _set(c, ListScreen.artists, SortKey.albumCount, false);
    expect(_three(c), ('added:asc', 'added:asc', 'albumCount:desc'));
    expect((p.getString('librarySort'), p.getBool('librarySortAscending')), ('added', true));
  });

  test('a screen outside the Library pins nothing and leaves the old pair', () async {
    final (c, p) = await _open({'librarySort': 'added'});
    await _set(c, ListScreen.tracks, SortKey.year, false);
    expect(c.read(settingsProvider).listSorts, {'tracks': 'year:desc'});
    expect(p.getString('librarySort'), 'added');
  });

  test('unknown entries are ignored one by one and logged once; an unknown screen is kept', () async {
    final lines = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add('$m');
    addTearDown(() => debugPrint = print);
    final (c, p) = await _open({
      'librarySort': 'added',
      'listSorts': '{"albums":"mood:asc","shelves":"title:asc","tracks":"year:desc"}',
    });
    expect(_three(c), ('added:desc', 'added:desc', 'added:desc'));
    expect(c.read(listSortProvider(ListScreen.tracks)).encode(), 'year:desc');
    SettingsStore(p).readSettings();
    expect(lines.where((l) => l.contains('shelves')), isNotEmpty);
    lines.clear();
    c.read(settingsStoreProvider)..readSettings()..readSettings();
    expect(lines, isEmpty);

    await _set(c, ListScreen.playlists, SortKey.title, true);
    // The one this version cannot read on a Library screen is replaced by what it showed there.
    expect(p.getString('listSorts'), contains('"albums":"added:desc"'));
    expect(p.getString('listSorts'), contains('"shelves":"title:asc"'));
  });

  test('a damaged map or a wrong type reads as absent', () async {
    for (final bad in <Object>['{broken', '[1]', 5, '{"albums":7}']) {
      final (c, _) = await _open({'librarySort': 'added', 'listSorts': bad});
      expect(_three(c), ('added:desc', 'added:desc', 'added:desc'), reason: '$bad');
    }
  });

  test('an unknown entry does not stop the pinning', () async {
    final (c, _) = await _open({'librarySort': 'added', 'listSorts': '{"albums":"mood:asc"}'});
    await _set(c, ListScreen.playlists, SortKey.title, true);
    expect(_three(c), ('title:asc', 'added:desc', 'added:desc'));
  });

  group('the pair written with the map', () {
    Future<void> as192(SharedPreferences p, String sort) => p.setString('librarySort', sort);
    AppSettings read(SharedPreferences p) => SettingsStore(p).readSettings();
    String shown(SharedPreferences p, ListScreen s) => listSortOf(read(p), s).encode();

    test('a choice made in 1.9.2 wins over the three saved, not over the other screens', () async {
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.year, false);
      await _set(c, ListScreen.tracks, SortKey.plays, false);
      await as192(p, 'plays');
      final before = _snapshot(p);
      for (final s in kLibrarySortScreens) {
        expect(shown(p, s), 'plays:desc', reason: s.name);
      }
      expect(shown(p, ListScreen.tracks), 'plays:desc');
      expect(_snapshot(p), before);
      // The next choice starts from what is shown.
      final (again, _) = await _open({for (final k in p.getKeys()) k: p.get(k)!});
      await _set(again, ListScreen.artists, SortKey.added, false);
      expect(_three(again), ('plays:desc', 'plays:desc', 'added:desc'));
    });

    test('the sync text after a choice in 1.9.2 carries the pair, not the stale entries', () async {
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.year, false);
      await as192(p, 'plays');
      expect(listSortsText(read(p)), '{"albums":"plays:desc","artists":"plays:desc","playlists":"plays:desc"}');
    });

    test('a direction-only flip in 1.9.2 wins on the three lists', () async {
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.plays, false);
      await p.setBool('librarySortAscending', true);
      for (final s in kLibrarySortScreens) {
        expect(shown(p, s), 'plays:asc', reason: s.name);
      }
    });

    test('«numero di album» keeps the pair, so the map stays good', () async {
      final (c, p) = await _open({'librarySort': 'added'});
      await _set(c, ListScreen.artists, SortKey.albumCount, false);
      expect(shown(p, ListScreen.artists), 'albumCount:desc');
    });

    test('a map without it is taken as it is, and it never travels', () async {
      expect(
        listSortOf(const AppSettings(librarySort: 'plays', listSorts: {'albums': 'year:desc'}), ListScreen.albums).encode(),
        'year:desc',
      );
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.year, false);
      expect(p.getString('listSorts'), contains('"librarySort":"year|false"'));
      expect(listSortsText(read(p)), isNot(contains('librarySort')));
    });

    test('a backup that went through 1.9.2 keeps the old map: its pair wins', () async {
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.year, false);
      final json = settingsToJson(p).cast<String, dynamic>();
      json['librarySort'] = {'t': 'string', 'v': 'added'};
      final (_, fresh) = await _open({});
      await applySettingsJson(fresh, json);
      expect(shown(fresh, ListScreen.albums), 'added:desc');
    });
  });

  group('backup', () {
    test('a pair without a direction brings the default one, not the direction of here', () async {
      final (_, p) = await _open({'librarySort': 'alpha', 'librarySortAscending': true});
      await applySettingsJson(p, {'librarySort': {'t': 'string', 'v': 'recent'}});
      expect(listSortOf(SettingsStore(p).readSettings(), ListScreen.albums).encode(), 'recent:desc');
    });

    const mine = '{"albums":"year:desc","artists":"title:asc","playlists":"title:asc","tracks":"plays:desc"}';

    test('one of 1.9.x shows its order again on the three lists, the other screens stay', () async {
      final (_, p) = await _open({'librarySort': 'title', 'listSorts': mine});
      await applySettingsJson(p, {'librarySort': {'t': 'string', 'v': 'added'}});
      final s = SettingsStore(p).readSettings();
      expect(s.listSorts, {'tracks': 'plays:desc'});
      expect(listSortOf(s, ListScreen.albums).encode(), 'added:desc');
    });

    test('one made here carries the map and the pair 1.9.2 reads', () async {
      final (c, p) = await _open({});
      await _set(c, ListScreen.albums, SortKey.year, false);
      final json = settingsToJson(p).cast<String, dynamic>();
      expect(json['librarySort'], {'t': 'string', 'v': 'year'});
      expect(json.containsKey('listSorts'), isTrue);

      final (_, fresh) = await _open({'listSorts': mine});
      await applySettingsJson(fresh, json);
      final s = SettingsStore(fresh).readSettings();
      expect(s.listSorts, SettingsStore(p).readSettings().listSorts);
    });
  });

  test('the wire text is sorted and always carries the three of the Library', () {
    expect(
      listSortsText(const AppSettings(listSorts: {'tracks': 'year:desc', 'shelves': 'x:asc'})),
      '{"albums":"recent:desc","artists":"recent:desc","playlists":"recent:desc","tracks":"year:desc"}',
    );
  });
}
