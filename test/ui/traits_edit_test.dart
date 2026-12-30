import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:codecore/core/platform.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/providers/traits_providers.dart';
import 'package:codecore/ui/widgets/bulk_actions.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:codecore/ui/widgets/track_actions/traits_sheet.dart';
import 'package:codecore/ui/widgets/track_details_sheet.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _FailingOps implements TraitsOps {
  @override
  Future<Never> sounds() => throw StateError('no');

  @override
  Future<void> edit(Iterable<int> ids, ManualEdit edit) => Future.error(StateError('disk full'));
}

class _SlowOps implements TraitsOps {
  final done = Completer<void>();

  @override
  Future<Never> sounds() => throw StateError('no');

  @override
  Future<void> edit(Iterable<int> ids, ManualEdit edit) => done.future;
}

const _title = 'Correggi ritmo, voce e lingua';

Future<List<Track>> _tracks(WidgetTester t, Harness h) async =>
    (await t.runAsync(() => (h.db.select(h.db.tracks)..orderBy([(r) => OrderingTerm.asc(r.id)])).get()))!;

TrackTraitsRepository _repo(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.text('open'))).read(trackTraitsRepositoryProvider);

Future<void> _measure(Harness h, int id, double bpm) => TrackTraitsRepository(h.db)
    .saveMeasure((id: id, path: '/m/$id', sizeBytes: 1, mtimeMs: 1), bpm: bpm, intensity: 0.2);

/// A page with one button that opens the sheet on [pick] of the library.
Future<void> _open(
  WidgetTester t,
  Harness h, {
  List<Track> Function(List<Track>)? pick,
  List<Override> extra = const [],
  double scale = 1,
  List<bool>? results,
}) async {
  final all = await _tracks(t, h);
  final picked = pick?.call(all) ?? [all.first];
  await h.pump(
    t,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            final wrote = await showTraitsSheet(context, picked);
            results?.add(wrote);
          },
          child: const Text('open'),
        ),
      ),
    ),
    extraOverrides: extra,
    textScale: scale,
  );
  await _reopen(t);
}

Future<void> _reopen(WidgetTester t) async {
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

String _field(WidgetTester t) => t.widget<TextField>(find.byKey(const ValueKey('traits-bpm'))).controller!.text;

Future<Map<int, dynamic>> _manual(WidgetTester t) async => (await t.runAsync(() => _repo(t).manualTraits()))!;

void main() {
  testWidgets('71 doubled is saved as 142; back to automatic returns to 71 and keeps the rest', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await t.runAsync(() => _measure(h, id, 71));
    final results = <bool>[];
    await _open(t, h, results: results);

    expect(find.text('71 \u00B7 misurato'), findsOneWidget);
    expect(_field(t), '71');
    await _tap(t, 'traits-double');
    expect(_field(t), '142');
    await _tap(t, 'traits-voice-false');
    await _tap(t, 'traits-save');
    expect(results, [true]);
    var m = (await _manual(t))[id]!;
    expect((m.bpm, m.sung, m.level, m.lang), (142.0, false, null, null));

    await _reopen(t);
    expect(_field(t), '142');
    expect(find.text('142 \u00B7 a mano'), findsOneWidget);
    await _tap(t, 'traits-auto-bpm');
    expect(_field(t), '');
    expect(find.text('Automatico'), findsOneWidget);
    await _tap(t, 'traits-save');
    m = (await _manual(t))[id]!;
    expect((m.bpm, m.sung), (null, false), reason: 'only the tempo went back');
    await _reopen(t);
    expect(_field(t), '71');
    await h.dispose(t);
  });

  testWidgets('12, text and 301 are refused; 30, 300 and a halved odd tempo are saved', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await _open(t, h);
    for (final bad in ['12', 'abc', '301']) {
      await t.enterText(find.byKey(const ValueKey('traits-bpm')), bad);
      await _tap(t, 'traits-save');
      expect(find.text('Scrivi un numero fra 30 e 300'), findsOneWidget, reason: bad);
      expect(await _manual(t), isEmpty, reason: bad);
    }
    for (final (text, saved) in [('30', 30.0), ('300', 300.0), ('35,5', 35.5)]) {
      await t.enterText(find.byKey(const ValueKey('traits-bpm')), text);
      await _tap(t, 'traits-save');
      expect((await _manual(t))[id]!.bpm, saved);
      await _reopen(t);
    }
    await t.enterText(find.byKey(const ValueKey('traits-bpm')), '71');
    await _tap(t, 'traits-halve');
    expect(_field(t), '35,5');
    await h.dispose(t);
  });

  testWidgets('a hand tempo reopens exactly, in the app language; a measured one stays rounded', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await t.runAsync(() => _measure(h, id, 71.4));
    await _open(t, h);
    expect(_field(t), '71');
    expect(find.text('71 \u00B7 misurato'), findsOneWidget);
    await _tap(t, 'traits-double');
    expect(_field(t), '142', reason: 'the number shown is doubled');
    await t.enterText(find.byKey(const ValueKey('traits-bpm')), '143');
    await _tap(t, 'traits-halve');
    await _tap(t, 'traits-save');
    expect((await _manual(t))[id]!.bpm, 71.5);
    await _reopen(t);
    expect(_field(t), '71,5');
    expect(find.text('71,5 \u00B7 a mano'), findsOneWidget);
    await _tap(t, 'traits-double');
    expect(_field(t), '143');
    await h.dispose(t);
  });

  testWidgets('Infinity, NaN and 1e400 are invalid: no scaling, no exception', (t) async {
    final h = await Harness.create(t, tracks: 1);
    await _open(t, h);
    for (final bad in ['Infinity', 'NaN', '1e400']) {
      await t.enterText(find.byKey(const ValueKey('traits-bpm')), bad);
      await _tap(t, 'traits-double');
      await _tap(t, 'traits-halve');
      expect(t.takeException(), isNull, reason: bad);
      expect(_field(t), bad);
      await _tap(t, 'traits-save');
      expect(find.text('Scrivi un numero fra 30 e 300'), findsOneWidget, reason: bad);
    }
    expect(await _manual(t), isEmpty);
    await h.dispose(t);
  });

  testWidgets('an emptied tempo is automatic for one song, «don\u2019t change» for several', (t) async {
    final h = await Harness.create(t, tracks: 2);
    final ids = [for (final r in await _tracks(t, h)) r.id];
    await t.runAsync(() => TrackTraitsRepository(h.db)
        .editManual(ids, (bpm: (150,), level: null, sung: null, langs: null), now: 1));
    await _open(t, h);
    await t.enterText(find.byKey(const ValueKey('traits-bpm')), '');
    await t.pump();
    expect(find.text('Automatico'), findsOneWidget);
    await _tap(t, 'traits-save');
    var m = await _manual(t);
    expect((m[ids[0]]!.bpm, m[ids[1]]!.bpm), (null, 150.0));

    await t.pumpWidget(const SizedBox());
    await _open(t, h, pick: (all) => all);
    await t.enterText(find.byKey(const ValueKey('traits-bpm')), '90');
    await t.enterText(find.byKey(const ValueKey('traits-bpm')), '');
    await _tap(t, 'traits-voice-true');
    await _tap(t, 'traits-save');
    m = await _manual(t);
    expect((m[ids[0]]!.bpm, m[ids[1]]!.bpm), (null, 150.0));
    await h.dispose(t);
  });

  testWidgets('one song: a tap on the chip already shown keeps it automatic', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await t.runAsync(() => _measure(h, id, 71));
    final results = <bool>[];
    await _open(t, h, results: results);
    final shown = [for (final c in t.widgetList<FilterChip>(find.byType(FilterChip))) if (c.selected) c.key];
    expect(shown, hasLength(1), reason: 'the measured level');
    await _tap(t, (shown.single! as ValueKey<String>).value);
    await _tap(t, 'traits-save');
    expect(results, [false]);
    expect(await _manual(t), isEmpty);
    await h.dispose(t);
  });

  testWidgets('Cancel while saving does not close the page under the sheet twice', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final ops = _SlowOps();
    await _open(t, h, extra: [traitsOpsProvider.overrideWithValue(ops)]);
    await _tap(t, 'traits-voice-true');
    await t.tap(find.byKey(const ValueKey('traits-save')));
    await t.pump();
    await t.tap(find.text('Annulla'));
    await t.pump(const Duration(milliseconds: 20));
    ops.done.complete();
    await t.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('each value says where it comes from; an untouched sheet writes nothing', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await t.runAsync(() async {
      await h.db.into(h.db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(id), details: const Value('{"bpm":96}')));
      await (h.db.update(h.db.tracks)..where((r) => r.id.equals(id)))
          .write(const TracksCompanion(lyricsPlain: Value('words')));
    });
    final results = <bool>[];
    await _open(t, h, results: results);
    expect(find.text('96 \u00B7 Deezer'), findsOneWidget);
    expect(find.text('dal testo'), findsOneWidget, reason: 'voice');
    expect(find.text('Non noto'), findsNWidgets(2), reason: 'intensity and language');
    await _tap(t, 'traits-save');
    expect(results, [false]);
    expect(await _manual(t), isEmpty);
    await h.dispose(t);
  });

  testWidgets('two languages at most, picked in order', (t) async {
    final h = await Harness.create(t, tracks: 1);
    final id = (await _tracks(t, h)).single.id;
    await _open(t, h);
    await _tap(t, 'traits-lang-it');
    await _tap(t, 'traits-lang-en');
    expect(t.widget<FilterChip>(find.byKey(const ValueKey('traits-lang-fr'))).onSelected, isNull);
    await _tap(t, 'traits-save');
    final m = (await _manual(t))[id]!;
    expect((m.lang, m.lang2), ('it', 'en'));
    await h.dispose(t);
  });

  testWidgets('several songs: differences said as such, only the touched field is written', (t) async {
    final h = await Harness.create(t, tracks: 3);
    final ids = [for (final r in await _tracks(t, h)) r.id];
    await t.runAsync(() async {
      await _measure(h, ids[0], 70);
      await _measure(h, ids[1], 120);
      await TrackTraitsRepository(h.db).editManual(
          [ids[0]], (bpm: null, level: (2,), sung: null, langs: ('it', null)), now: 1);
    });
    await _open(t, h, pick: (all) => all);
    expect(find.text('3 brani scelti'), findsOneWidget);
    expect(find.text('Valori diversi'), findsNWidgets(3), reason: 'tempo, intensity, language');
    expect(find.text('Non cambiare'), findsNWidgets(2), reason: 'hint of the field and head of voice');
    expect(find.text('Torna automatico'), findsNothing);
    expect(t.widgetList<FilterChip>(find.byType(FilterChip)).any((c) => c.selected), isFalse);
    // A second tap takes a choice back.
    await _tap(t, 'traits-level-0');
    await _tap(t, 'traits-level-0');
    await _tap(t, 'traits-lang-fr');
    await _tap(t, 'traits-lang-fr');
    await _tap(t, 'traits-voice-false');
    expect(find.text('3 brani'), findsOneWidget);
    expect(find.text('Salva su 3'), findsOneWidget);
    await _tap(t, 'traits-save');
    final m = await _manual(t);
    expect([for (final id in ids) m[id]!.sung], [false, false, false]);
    expect((m[ids[0]]!.level, m[ids[0]]!.lang, m[ids[1]]!.level, m[ids[1]]!.lang), (2, 'it', null, null));
    expect([for (final id in ids) m[id]!.bpm], [null, null, null]);
    await h.dispose(t);
  });

  testWidgets('a failed write keeps the sheet open, says so and is logged', (t) async {
    final h = await Harness.create(t, tracks: 2);
    final log = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => log.add(m ?? '');
    addTearDown(() => debugPrint = print);
    await _open(t, h, pick: (all) => all, extra: [traitsOpsProvider.overrideWithValue(_FailingOps())]);
    await _tap(t, 'traits-voice-true');
    await _tap(t, 'traits-save');
    debugPrint = print;
    expect(find.text(_title), findsOneWidget);
    expect(find.text('Correzione non salvata, riprova'), findsOneWidget);
    expect(log.any((l) => l.contains('hand correction not written') && l.contains('disk full')), isTrue, reason: '$log');
    await h.dispose(t);
  });

  testWidgets('menu and details offer it on library and saved streamed songs, not on episodes', (t) async {
    final h = await Harness.create(t, tracks: 4);
    await t.runAsync(() async {
      final rows = await h.db.select(h.db.tracks).get();
      Future<void> set(Track r, TracksCompanion c) =>
          (h.db.update(h.db.tracks)..where((x) => x.id.equals(r.id))).write(c);
      await set(rows[1], const TracksCompanion(kind: Value(kStreamKind), saved: Value(true), path: Value('youtube:abc')));
      await set(rows[2], const TracksCompanion(kind: Value(kEpisodeKind)));
      await set(rows[3], const TracksCompanion(kind: Value(kStreamKind), path: Value('youtube:def')));
    });
    final all = await _tracks(t, h);
    late BuildContext page;
    late WidgetRef ref;
    await h.pump(t, Scaffold(body: Consumer(builder: (c, r, _) {
      page = c;
      ref = r;
      return const SizedBox();
    })));
    List<String> menu(Track track) => [for (final g in trackActions(page, ref, track)) for (final a in g.actions) a.label];
    List<String> bulk(List<Track> tracks) => [
      for (final g in bulkActions(page, ref, tracks, const BulkContext(), done: () {}))
        for (final a in g.actions) a.label,
    ];
    expect(menu(all[0]), contains(_title));
    expect(menu(all[1]), contains(_title));
    expect(menu(all[2]), isNot(contains(_title)));
    expect(menu(all[3]), isNot(contains(_title)), reason: 'streamed, not saved');
    expect(bulk(all), contains(_title));
    expect(bulk([all[2]]), isNot(contains(_title)));
    for (final (track, offered) in [(all[0], true), (all[1], true), (all[2], false)]) {
      await h.pump(t, Scaffold(body: TrackDetailsSheet(track: track)));
      expect(find.text(_title), offered ? findsOneWidget : findsNothing, reason: track.title);
    }
    await h.dispose(t);
  });

  testWidgets('360 dp at text scale 2.0 with the keyboard: reachable, 48 dp, labelled', (t) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final semantics = t.ensureSemantics();
    final h = await Harness.create(t, tracks: 1);
    await _open(t, h, scale: 2);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    expect(t.getBottomLeft(find.byKey(const ValueKey('traits-save'))).dy, lessThanOrEqualTo(500));
    await _tap(t, 'traits-lang-hi');
    final chip = t.getSemantics(find.byKey(const ValueKey('traits-lang-hi')));
    expect(chip.flagsCollection.isSelected, Tristate.isTrue);
    expect(find.bySemanticsLabel('Torna automatico, Ritmo (BPM)'), findsOneWidget);
    expect(t.takeException(), isNull);
    debugIsDesktopOverride = null;
    semantics.dispose();
    await h.dispose(t);
  });
}
