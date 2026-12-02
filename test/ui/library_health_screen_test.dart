import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/better_version_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_health_ops.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/services/library/track_editor.dart';
import 'package:codecore/services/library/track_file_sync.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:codecore/ui/screens/library/library_health_screen.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

/// Real time for the database and the duplicate isolate, then the animations.
Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

class _FakeEnrich extends EnrichJobNotifier {
  List<int>? started;

  @override
  EnrichJobState build() => const EnrichJobState();

  @override
  bool start(List<int> ids, {void Function()? onFinished}) {
    started = ids;
    return true;
  }
}

class _SpyEditor extends TrackEditor {
  _SpyEditor(super.db, super.tags, {required this.on});

  final bool on;
  final written = <List<int>>[];

  @override
  bool get writesFiles => on;

  @override
  Future<TagFileOutcome> writeToFiles(List<Track> tracks, TagChanges Function(Track) changes, {bool backup = true}) async {
    if (!on) return TagFileOutcome.none;
    written.add([for (final t in tracks) t.id]);
    return TagFileOutcome(attempted: tracks.length);
  }
}

/// 5 tracks: Song 0..2 have no cover and no lyrics, Song 3 has a hand-picked cover, Song 4 is complete.
Future<Harness> _open(WidgetTester t, {List<Override> extra = const [], Future<void> Function(Harness)? seed}) async {
  t.view.physicalSize = const Size(400, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 5);
  await t.runAsync(() async {
    await h.db.customUpdate("UPDATE tracks SET year = 2000, genre = 'Rock'");
    await h.db.customUpdate("UPDATE tracks SET has_cover = 1, cover_key = 'manual', cover_source = 2, lyrics_plain = 'x' WHERE title = 'Song 3'");
    await h.db.customUpdate("UPDATE tracks SET has_cover = 1, lyrics_plain = 'la la' WHERE title = 'Song 4'");
    await seed?.call(h);
  });
  await h.pump(t, const LibraryHealthScreen(), extraOverrides: extra);
  await _settle(t);
  return h;
}

Finder _count(String name) => find.byKey(ValueKey('health-count-$name'));

String _text(WidgetTester t, Finder f) => t.widget<Text>(f).data!;

/// Opens a category and ticks the rows whose titles are given.
Future<void> _pick(WidgetTester t, String category, List<String> titles) async {
  await t.tap(_count(category));
  await _settle(t);
  for (final title in titles) {
    await t.tap(find.text(title));
  }
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('the Library menu has the entry with the total of problems (R-346)', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 4);
    await t.runAsync(() => h.db.customUpdate("UPDATE tracks SET year = 2000, genre = 'Rock'"));
    await h.pump(t, const LibraryScreen());
    await _settle(t);
    await t.tap(find.byTooltip('Altre azioni'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 400));
    // 4 tracks with no cover and no lyrics: 4 + 4.
    expect(find.text('Controllo della libreria (8)'), findsOneWidget);
    await t.tap(find.text('Controllo della libreria (8)'));
    await _settle(t);
    expect(find.text('Brani in ordine'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the page answers first (N of M in order) and counts each category', (t) async {
    final h = await _open(t);
    expect(_text(t, find.byKey(const ValueKey('health-in-order'))), '2'); // Song 3 and Song 4
    expect(find.text('di 5'), findsOneWidget);
    expect(_text(t, _count('noCover')), '3');
    expect(_text(t, _count('noLyrics')), '3');
    expect(_text(t, _count('duplicates')), '0');
    expect(_text(t, _count('unavailable')), '—'); // not checked yet
    expect(find.byKey(const ValueKey('health-check')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the unavailable cell says its label once for TalkBack', (t) async {
    final sem = t.ensureSemantics();
    final h = await _open(t);
    final label = t.getSemantics(find.bySemanticsLabel(RegExp('Non più disponibili online')).first).label;
    expect('Non più disponibili online'.allMatches(label), hasLength(1), reason: label);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('Arricchisci asks for the 3 listed tracks and leaves the hand-picked cover alone (D-117, D-121)', (t) async {
    final job = _FakeEnrich();
    final h = await _open(t, extra: [enrichJobProvider.overrideWith(() => job)]);
    await _pick(t, 'noCover', ['Song 0', 'Song 1', 'Song 2']);
    expect(find.text('Song 3'), findsNothing); // its cover is its own: not a problem
    expect(find.text('Arricchisci 3 brani'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('health-enrich')));
    await t.pump(const Duration(milliseconds: 100));
    expect(job.started, hasLength(3));
    final row = await t.runAsync(() => (h.db.select(h.db.tracks)..where((x) => x.coverSource.equals(2))).getSingle());
    expect(row!.coverKey, 'manual');
    await h.dispose(t);
  });

  testWidgets('«Scrivi i tag nei file» is absent with the writing off and writes once with it on (R-349)', (t) async {
    final spies = <bool, _SpyEditor>{};
    Override editor(bool on) => trackEditorProvider.overrideWith((ref) {
      return spies[on] = _SpyEditor(ref.watch(databaseProvider), ref.watch(tagReaderProvider), on: on);
    });
    var h = await _open(t, extra: [editor(false)]);
    await _pick(t, 'noCover', ['Song 0']);
    expect(find.byKey(const ValueKey('health-write-tags')), findsNothing);
    expect(spies[false]!.written, isEmpty);
    await h.dispose(t);

    h = await _open(t, extra: [editor(true)]);
    await _pick(t, 'noCover', ['Song 0']);
    await t.tap(find.byKey(const ValueKey('health-write-tags')));
    await t.pump(const Duration(milliseconds: 100));
    expect(spies[true]!.written, hasLength(1));
    expect(spies[true]!.written.single, hasLength(1));
    await h.dispose(t);
  });

  testWidgets('«Togli» is absent for tracks with files and works on a missing one (R-349)', (t) async {
    final h = await _open(
      t,
      seed: (h) => h.db.customUpdate("UPDATE tracks SET missing = 1 WHERE title = 'Song 2'"),
    );
    await _pick(t, 'noCover', ['Song 0']);
    expect(find.byKey(const ValueKey('health-remove')), findsNothing);
    expect(find.text('Rimuovi dalla libreria'), findsNothing);
    // Asked directly, a row with its file is still not removed.
    final container = ProviderScope.containerOf(t.element(find.byType(LibraryHealthScreen, skipOffstage: false)));
    final withFile = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.firstWhere((r) => !r.missing);
    expect(await t.runAsync(() => container.read(libraryHealthOpsProvider).remove([withFile])), 0);

    await t.tap(find.byTooltip('Indietro'));
    await _settle(t);
    await _pick(t, 'missing', ['Song 2']);
    await t.tap(find.byKey(const ValueKey('health-remove')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Togliere 1 brano dalla libreria?'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Rimuovi dalla libreria').last);
    await _settle(t);
    final left = await t.runAsync(() => h.db.select(h.db.tracks).get());
    expect(left, hasLength(4));
    await h.dispose(t);
  });

  testWidgets('hiding 2 tracks lowers their category by 2 (R-350)', (t) async {
    final h = await _open(t);
    await _pick(t, 'noCover', ['Song 0', 'Song 1']);
    expect(_text(t, find.byKey(const ValueKey('health-list-count'))), startsWith('3 '));
    await t.tap(find.byKey(const ValueKey('health-hide')));
    await _settle(t);
    expect(_text(t, find.byKey(const ValueKey('health-list-count'))), startsWith('1 '));
    final hidden = await t.runAsync(() => (h.db.select(h.db.tracks)..where((x) => x.ignored.equals(true))).get());
    expect(hidden, hasLength(2));
    await t.tap(find.byTooltip('Indietro'));
    await _settle(t);
    expect(_text(t, _count('noCover')), '1');
    await h.dispose(t);
  });

  testWidgets('duplicates: «Tieni questo» keeps one copy and hides the other (R-351)', (t) async {
    final h = await _open(
      t,
      seed: (h) => h.db.customUpdate("UPDATE tracks SET title = 'Same', artist = 'A' WHERE title IN ('Song 0', 'Song 1')"),
    );
    expect(_text(t, _count('duplicates')), '1');
    await t.tap(_count('duplicates'));
    await _settle(t);
    expect(find.text('Tieni questo'), findsNWidgets(2));
    await t.tap(find.text('Tieni questo').first);
    await _settle(t);
    final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
    expect(rows!.where((r) => r.ignored), hasLength(1));
    await h.dispose(t);
  });

  testWidgets('low quality rows offer the better version where yt-dlp is available', (t) async {
    final h = await _open(
      t,
      extra: [betterVersionAvailableProvider.overrideWithValue(true)],
      seed: (h) => h.db.customUpdate("UPDATE tracks SET bitrate_kbps = 96 WHERE title = 'Song 0'"),
    );
    await t.tap(_count('lowQuality'));
    await _settle(t);
    expect(find.text('Versione migliore'), findsOneWidget);
    await h.dispose(t);
  });
}
