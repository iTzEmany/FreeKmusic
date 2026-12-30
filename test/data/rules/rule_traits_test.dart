import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/data/rules/rule_ast.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Intensity, voice, language and the BPM of R-433 in the rules (R-436).
void main() {
  late AppDatabase db;
  late TrackRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
  });
  tearDown(() => db.close());

  Future<int> add(int n, {TrackTraitsTableCompanion? traits, String? lyrics, String? details, bool instrumental = false, String? title}) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3',
          title: title ?? 'S$n',
          albumKey: 'a',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          lyricsPlain: Value(lyrics),
        ));
    if (traits != null) {
      await db.into(db.trackTraitsTable).insertOnConflictUpdate(traits.copyWith(trackId: Value(id)));
    }
    if (details != null || instrumental) {
      await db.into(db.trackEnrich).insert(TrackEnrichCompanion(
          trackId: Value(id), details: Value(details), instrumental: Value(instrumental)));
    }
    return id;
  }

  Future<Set<int>> run(String rules) async {
    final parsed = parseRules(rules);
    expect(parsed.warnings, isEmpty, reason: rules);
    return {for (final t in await repo.watchByRules(parsed.expr).first) t.id};
  }

  for (final rule in ['bpm:140', 'intensita:alta', 'voce:cantato', 'lingua:it']) {
    test('an open list with $rule follows a correction', () async {
      final id = await add(1);
      final ids = repo.watchByRules(parseRules(rule).expr).map((l) => [for (final t in l) t.id]);
      final seen = expectLater(ids, emitsInOrder([isEmpty, [id]]));
      await pumpEventQueue();
      await TrackTraitsRepository(db).editManual(
        [id],
        (bpm: (140,), level: (2,), sung: (true,), langs: ('it', null)),
        now: 1000,
      );
      await seen;
    });
  }

  test('voice: hand, then text or Deezer flag; unknown is neither, and «non è» keeps it', () async {
    final sung = await add(1, lyrics: 'la la');
    final flag = await add(2, instrumental: true);
    final byHand = await add(3, lyrics: 'la', traits: const TrackTraitsTableCompanion(myVoice: Value(0)));
    final unknown = await add(4);
    expect(await run('voce:strumentale'), {flag, byHand});
    expect(await run('voce:"cantato",'), {sung});
    expect(await run('-voce:strumentale'), {sung, unknown});
    expect(await run('voce:"cantato","strumentale"'), {sung, flag, byHand});
  });

  test('voice: a title that says instrumental counts, after the hand and the text (R-430)', () async {
    final titled = await add(1, title: 'Song (Instrumental)');
    final dashed = await add(2, title: 'Song - instrumental');
    final sung = await add(3, title: 'Song (Instrumental)', lyrics: 'la');
    final byHand = await add(4, title: 'Song [instrumental]', traits: const TrackTraitsTableCompanion(myVoice: Value(1)));
    await add(5, title: 'Instrumentally yours');
    expect(await run('voce:strumentale'), {titled, dashed});
    expect(await run('voce:cantato'), {sung, byHand});
    final traits = TrackTraitsRepository(db);
    final sounds = await traits.allSounds();
    expect([sounds[titled]!.sung, sounds[dashed]!.sung, sounds[sung]!.sung], [false, false, true]);
    final one = await traits.watchTraits(titled).first;
    expect([one.sung, one.voiceSource], [false, TraitSource.flag]);
  });

  test('a rule on a trait is read again every few seconds while measuring, at once after a hand correction', () {
    fakeAsync((async) {
      // Its own database: the streams and timers must live in the fake zone.
      final own = AppDatabase(NativeDatabase.memory());
      final traits = TrackTraitsRepository(own);
      final ids = <int>[];
      for (var n = 0; n < 12; n++) {
        unawaited(own
            .into(own.tracks)
            .insert(TracksCompanion.insert(
                path: '/m/$n.mp3', title: 'S', albumKey: 'a', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1))
            .then(ids.add));
      }
      async.flushMicrotasks();
      final seen = <int>[];
      final sub = TrackRepository(own).watchByRules(parseRules('bpm:140').expr).listen((l) => seen.add(l.length));
      async.flushMicrotasks();
      expect(seen, [0], reason: 'the first value at once');
      for (var i = 0; i < 10; i++) {
        unawaited(traits.saveMeasure((id: ids[i], path: '', sizeBytes: 1, mtimeMs: 1), bpm: 140, intensity: 1));
        async.elapse(const Duration(seconds: 1));
      }
      expect(seen.length, lessThanOrEqualTo(3), reason: 'ten saves in ten seconds');
      async.elapse(const Duration(seconds: 10));
      expect(seen.last, 10, reason: 'the last write is read');
      unawaited(traits.saveMeasure((id: ids[10], path: '', sizeBytes: 1, mtimeMs: 1), bpm: 140, intensity: 1));
      async.flushMicrotasks();
      unawaited(traits.editManual([ids[11]], (bpm: (140,), level: null, sung: null, langs: null), now: 1000));
      async.elapse(const Duration(seconds: 1));
      expect(seen.last, 12, reason: 'a hand correction does not wait');
      unawaited(traits.saveMeasure((id: ids[0], path: '', sizeBytes: 1, mtimeMs: 1), bpm: 90, intensity: 1));
      async.flushMicrotasks();
      unawaited(sub.cancel());
      unawaited(own.close());
      async.elapse(const Duration(seconds: 1));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('language: either of the two of a song; a hand value replaces both', () async {
    final first = await add(1, traits: const TrackTraitsTableCompanion(lang: Value('it')));
    final second = await add(2, traits: const TrackTraitsTableCompanion(lang: Value('en'), lang2: Value('it')));
    final replaced = await add(3, traits: const TrackTraitsTableCompanion(lang: Value('it'), myLang: Value('fr')));
    final none = await add(4);
    expect(await run('lingua:it'), {first, second});
    expect(await run('lingua:italiano'), {first, second});
    expect(await run('language:french'), {replaced});
    expect(await run('-lingua:it'), {replaced, none});
  });

  test('intensity: equal to allSounds() on 100 songs, ties and hand levels included', () async {
    for (var i = 0; i < 100; i++) {
      await add(i, traits: i % 10 == 9
          ? null
          : TrackTraitsTableCompanion(
              intensity: Value((i % 4).toDouble() + (i < 20 ? 0 : 1)), // long runs of equal values
              myLevel: Value(i % 13 == 0 ? 2 : null)));
    }
    final sounds = await TrackTraitsRepository(db).allSounds();
    Set<int> at(int level) => {for (final e in sounds.entries) if (e.value.level == level) e.key};
    expect(await run('intensita:bassa'), at(0));
    expect(await run('intensita:media'), at(1));
    expect(await run('intensità:alta'), at(2));
    expect(await run('intensity:"low","high"'), {...at(0), ...at(2)});
    expect(await run('-intensita:alta'), sounds.keys.toSet().difference(at(2)));
    expect([at(0).length, at(2).length], everyElement(greaterThan(0)));
  });

  test('bpm: hand, then measured, then Deezer, rounded as it is read', () async {
    final measured = await add(1, traits: const TrackTraitsTableCompanion(bpm: Value(95.0)));
    await add(2, traits: const TrackTraitsTableCompanion(bpm: Value(95.0), myBpm: Value(140.0)));
    final deezer = await add(3, details: '{"bpm": 100.4}');
    await add(4, details: '{"bpm": 95}', traits: const TrackTraitsTableCompanion(bpm: Value(160.0)));
    final rounded = await add(5, traits: const TrackTraitsTableCompanion(bpm: Value(89.6)));
    expect(await run('bpm:90..100'), {measured, deezer, rounded});
    expect(await run('bpm:100'), {deezer});
    expect(await run('bpm>100'), isNot(contains(deezer)));
  });

  test('the saved text is canonical and reads back; a wrong value is text with a warning', () {
    for (final (typed, saved) in [
      ('intensity:high', 'intensita:"alta",'),
      ('voice:instrumental', 'voce:"strumentale",'),
      ('language:english', 'lingua:"en",'),
      ('-voce:"cantato","strumentale"', '-voce:"cantato","strumentale"'),
    ]) {
      final p = parseRules(typed);
      expect(p.expr.canonical, saved);
      expect(p.warnings, isEmpty);
      expect(parseRules(saved).expr, p.expr);
    }
    for (final bad in ['voce:forte', 'lingua:xx', 'intensita>alta', 'voce:"cantato","x"']) {
      final p = parseRules(bad);
      expect(p.warnings.single.kind, RuleWarningKind.badValue, reason: bad);
      expect(p.expr, isA<RuleText>(), reason: bad);
    }
    expect(parseRules('umore:triste').warnings.single.kind, RuleWarningKind.unknownField);
  });
}
