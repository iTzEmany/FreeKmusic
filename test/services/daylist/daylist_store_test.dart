import 'dart:convert';
import 'dart:io';
import '../../support/temp_dir.dart' show tempDir;

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/daylist/daylist_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'daylist_builder_test.dart' show cand, track;

void main() {
  late Directory dir;
  late DaylistStore store;
  final until = DateTime(2026, 11, 10);

  setUp(() {
    dir = tempDir();
    store = DaylistStore(() async => File(p.join(dir.path, 'daylist.json')));
  });

  final library = [for (var i = 1; i <= 20; i++) track(i, 'Soul')];

  Future<void> save() => store.save(
    key: 'k',
    until: until,
    result: DaylistResult(
      slotIndex: 5,
      items: [
        for (final t in library) DaylistItem.own(t),
        DaylistItem.suggested(cand('yt1', 'Song 1')),
      ],
      genres: const ['Soul'],
      tooFew: false,
    ),
  );

  /// The library as the database now has it: [change] applied to the tracks it names.
  Future<DaylistResult?> load({
    Map<int, Track Function(Track)> change = const {},
    String key = 'k',
    DateTime? at,
  }) => store.load(
    key: key,
    until: at ?? until,
    tracksOf: (ids) async => [
      for (final id in ids)
        if (id <= 20) (change[id] ?? (t) => t)(library[id - 1]),
    ],
  );

  test(
    'what was saved comes back, in order, suggested songs included',
    () async {
      await save();
      final r = (await load())!;
      expect(r.items, hasLength(21));
      expect(r.items.last.suggestion?.result.id, 'yt1');
      expect(
        [for (final i in r.items.take(20)) i.track!.id],
        [for (var i = 1; i <= 20; i++) i],
      );
      expect(r.genres, ['Soul']);
    },
  );

  test(
    'a song that became missing, hidden or not music is gone at load',
    () async {
      await save();
      final r = (await load(
        change: {
          1: (t) => t.copyWith(missing: true),
          2: (t) => t.copyWith(ignored: true),
          3: (t) => t.copyWith(kind: 2),
        },
      ))!;
      expect(r.items, hasLength(18));
      expect(
        r.items.where((i) => i.track != null && i.track!.id <= 3),
        isEmpty,
      );
    },
  );

  test('a saved shadow row is a library song, an unsaved one is not', () async {
    await save();
    final r = (await load(
      change: {
        1: (t) => t.copyWith(kind: 2, saved: true),
        2: (t) => t.copyWith(kind: 2),
      },
    ))!;
    expect(r.items.where((i) => i.track != null).map((i) => i.track!.id), contains(1));
    expect(r.items.where((i) => i.track?.id == 2), isEmpty);
  });

  test(
    'too many songs gone (under 15 left): no daylist, it is made again',
    () async {
      await save();
      expect(
        await load(
          change: {
            for (var i = 1; i <= 7; i++) i: (t) => t.copyWith(missing: true),
          },
        ),
        isNull,
      ); // 14 left
      expect(
        await load(
          change: {
            for (var i = 1; i <= 6; i++) i: (t) => t.copyWith(missing: true),
          },
        ),
        isNotNull,
      ); // 15 left
    },
  );

  test('another key or another end of slot: stale', () async {
    await save();
    expect(await load(key: 'other'), isNull);
    expect(await load(at: DateTime(2026, 11, 11)), isNull);
  });

  group('recent (phase 231)', () {
    File file() => File(p.join(dir.path, 'daylist.json'));

    test('an old daylist.json without recent loads, with no history', () async {
      await save();
      final j = jsonDecode(await file().readAsString()) as Map<String, dynamic>
        ..remove('recent');
      await file().writeAsString(jsonEncode(j));
      expect(await load(), isNotNull);
      expect(await store.recent(), isEmpty);
    });

    test('a malformed recent reads as empty and the daylist still loads', () async {
      await save();
      final j = jsonDecode(await file().readAsString()) as Map<String, dynamic>;
      for (final bad in <Object>['x', 5, [1, 'a', null], {'a': 1}]) {
        j['recent'] = bad;
        await file().writeAsString(jsonEncode(j));
        expect(await store.recent(), anyOf(isEmpty, [<int>{}]), reason: '$bad');
        expect(await load(), isNotNull);
      }
    });

    test('at most 5 sets, newest first', () async {
      for (var n = 0; n < 7; n++) {
        await store.save(
          key: 'k',
          until: until,
          result: DaylistResult(
            slotIndex: 5,
            items: [for (var i = 1; i <= 15; i++) DaylistItem.own(track(n * 100 + i, 'Soul'))],
            genres: const [],
            tooFew: false,
          ),
        );
      }
      final r = await store.recent();
      expect((jsonDecode(await file().readAsString()) as Map)['recent'], hasLength(DaylistStore.recentKept));
      expect(r, hasLength(DaylistStore.recentKept));
      expect([for (final s in r) s.first ~/ 100], [6, 5, 4, 3, 2]);
    });

    test('clear(keepRecent) drops the daylist but keeps the history; clear() drops all', () async {
      await save();
      await store.clear(keepRecent: true);
      expect(await store.recent(), hasLength(1));
      expect(await load(), isNull);
      expect(await store.trackIds(), isEmpty);
      await store.clear();
      expect(await file().exists(), isFalse);
    });
  });
}
