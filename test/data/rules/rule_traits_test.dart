import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/data/rules/rule_ast.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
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

  Future<int> add(int n, {TrackTraitsTableCompanion? traits, String? lyrics, String? details, bool instrumental = false}) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3',
          title: 'S$n',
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
