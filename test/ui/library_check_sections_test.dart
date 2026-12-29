import 'dart:io';

import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/providers/better_version_providers.dart';
import 'package:codecore/providers/library_check_providers.dart';
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/providers/duplicate_providers.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:codecore/services/library/file_hasher.dart' show FileHasher;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import 'package:codecore/core/text/format_utils.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

/// Real time for the database and the duplicate isolate, then the animations.
Future<void> _settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

/// Real files behind tracks 1..5 (track N is N thousand bytes long), so «delete the files too» sees them.
Future<Directory> _realFiles(WidgetTester t, Harness h, {bool sameSize = false}) async {
  final dir = tempDir('check_files_');
  await t.runAsync(() async {
    for (var id = 1; id <= 5; id++) {
      final path = '${dir.path}/$id.mp3';
      final size = sameSize ? 1000 : id * 1000;
      File(path).writeAsBytesSync(List.filled(size, 0));
      await h.db.customUpdate("UPDATE tracks SET path = '$path', size_bytes = $size WHERE id = $id");
    }
  });
  return dir;
}

late Directory _dir;

Future<void> _merge(WidgetTester t) async {
  await t.ensureVisible(find.text('Unisci').first);
  await t.pumpAndSettle();
  await t.tap(find.text('Unisci').first);
  await t.pump(const Duration(milliseconds: 100));
  await _settle(t);
  await _settle(t);
}

const _complete =
    "UPDATE tracks SET year = 2000, genre = 'Rock', has_cover = 1, lyrics_plain = 'la', album = 'Alb'";

/// 5 tracks (Song 0..4, ids 1..5) with the harness defaults: no cover, no lyrics, no year or genre. [seed] runs
/// SQL on them; [complete] first makes every track fine.
Future<Harness> _open(
  WidgetTester t, {
  LibraryCheckSection? section,
  List<String> seed = const [],
  bool complete = false,
  Size size = const Size(400, 900),
  bool better = false,
  FileHasher? hash,
  double textScale = 1,
  CcColors colors = CcColors.notte,
  bool files = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 5);
  await t.runAsync(() async {
    if (complete) await h.db.customUpdate(_complete);
    for (final q in seed) {
      await h.db.customUpdate(q);
    }
  });
  if (files) _dir = await _realFiles(t, h, sameSize: hash != null);
  await h.pump(
    t,
    LibraryCheckScreen(initialSection: section),
    textScale: textScale,
    colors: colors,
    extraOverrides: [
      if (better) betterVersionAvailableProvider.overrideWithValue(true),
      duplicateHasherProvider.overrideWithValue(
        hash ?? (p) async => p,
      ), // the files do not exist: one hash per path
    ],
  );
  await _settle(t);
  await _settle(t); // the section's own query (duplicates run in an isolate)
  _h = h;
  return h;
}

/// The harness of the running test: closed by [_tw] (a pending drift timer fails the test otherwise).
Harness? _h;

void _tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await _h!.dispose(t);
    });

Finder _body(LibraryCheckSection s) =>
    find.byKey(ValueKey('check-body-${s.name}'));

Finder _primary(int id) => find.byKey(ValueKey('check-primary-$id'));

String _count(WidgetTester t, LibraryCheckSection s) =>
    t.widget<Text>(find.byKey(ValueKey('check-count-${s.name}'))).data!;

void main() {
  group('a section lists its rows, each with its action', () {
    _tw('missing tags', (t) async {
      await _open(t, section: LibraryCheckSection.missingTags);
      expect(find.text('Song 0'), findsOneWidget);
      expect(_primary(1), findsOneWidget);
      expect(find.text('Cerca tutti (5)'), findsOneWidget);
      expect(find.text('Ignora…'), findsOneWidget);
    });

    _tw('no cover', (t) async {
      await _open(t, section: LibraryCheckSection.noCover);
      expect(find.text('Song 1'), findsOneWidget);
      expect(
        find.descendant(of: _primary(2), matching: find.text('Cerca')),
        findsOneWidget,
      );
      expect(find.text('Cerca tutti (5)'), findsOneWidget);
    });

    _tw('no lyrics', (t) async {
      await _open(
        t,
        section: LibraryCheckSection.noLyrics,
        seed: ["UPDATE tracks SET lyrics_plain = 'x' WHERE title = 'Song 4'"],
      );
      expect(find.text('Song 0'), findsOneWidget);
      expect(find.text('Song 4'), findsNothing);
      expect(find.text('Cerca tutti (4)'), findsOneWidget);
    });

    _tw('nothing found online: Riprova per row, Va bene così in the menu', (
      t,
    ) async {
      await _open(
        t,
        section: LibraryCheckSection.nothingFound,
        seed: ["UPDATE tracks SET enrich_status = 2 WHERE title = 'Song 0'"],
      );
      expect(find.text('Song 0'), findsOneWidget);
      expect(
        find.descendant(of: _primary(1), matching: find.text('Riprova')),
        findsOneWidget,
      );
      await t.tap(find.byKey(const ValueKey('check-more-1')));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Va bene così'), findsOneWidget);
    });

    _tw('not found: Ritrova, remove from the library', (t) async {
      await _open(
        t,
        section: LibraryCheckSection.missing,
        seed: ["UPDATE tracks SET missing = 1 WHERE title = 'Song 1'"],
      );
      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('/m/t1.mp3'), findsOneWidget);
      expect(
        find.descendant(of: _primary(2), matching: find.text('Ritrova')),
        findsOneWidget,
      );
      expect(find.text('Rimuovi dalla libreria (1)'), findsOneWidget);
    });

    _tw('broken files', (t) async {
      await _open(
        t,
        section: LibraryCheckSection.broken,
        seed: ['UPDATE tracks SET duration_ms = 0 WHERE title = \'Song 2\''],
      );
      expect(find.text('Song 2'), findsOneWidget);
      expect(find.text('Ignora…'), findsOneWidget);
    });

    _tw('low quality: better version where yt-dlp exists', (t) async {
      await _open(
        t,
        section: LibraryCheckSection.lowQuality,
        seed: ["UPDATE tracks SET bitrate_kbps = 96 WHERE title = 'Song 3'"],
        better: true,
      );
      expect(find.text('Song 3'), findsOneWidget);
      expect(
        find.descendant(
          of: _primary(4),
          matching: find.text('Versione migliore'),
        ),
        findsOneWidget,
      );
    });

    _tw('duplicates: the group card with its two ways out', (t) async {
      await _open(
        t,
        section: LibraryCheckSection.duplicates,
        seed: ["UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)"],
      );
      expect(find.text('Non sono duplicati'), findsOneWidget);
      expect(find.text('Unisci'), findsOneWidget);
    });

    _tw('not available online: not checked, with the button to start', (
      t,
    ) async {
      await _open(t, section: LibraryCheckSection.unavailable);
      expect(find.byKey(const ValueKey('check-check-now')), findsOneWidget);
      expect(_count(t, LibraryCheckSection.unavailable), '—');
    });
  });

  group('no problem: one sentence and the way to check again (F-1411)', () {
    for (final s in [
      LibraryCheckSection.missingTags,
      LibraryCheckSection.noCover,
      LibraryCheckSection.noLyrics,
      LibraryCheckSection.missing,
      LibraryCheckSection.broken,
      LibraryCheckSection.lowQuality,
      LibraryCheckSection.duplicates,
    ]) {
      _tw(s.name, (t) async {
        await _open(t, section: s, complete: true);
        expect(find.byKey(ValueKey('check-empty-${s.name}')), findsOneWidget);
        expect(find.byKey(const ValueKey('check-recheck')), findsOneWidget);
        expect(find.text('Cerca tutti (0)'), findsNothing);
        expect(_count(t, s), '0');
      });
    }
  });

  _tw('the section asked for is open and on screen; the others stay closed', (
    t,
  ) async {
    await _open(
      t,
      section: LibraryCheckSection.broken,
      seed: ["UPDATE tracks SET duration_ms = 0 WHERE title = 'Song 2'"],
    );
    expect(_body(LibraryCheckSection.broken), findsOneWidget);
    expect(_body(LibraryCheckSection.noCover), findsNothing);
    final r = t.getRect(find.byKey(const ValueKey('check-count-broken')));
    expect(r.top, inInclusiveRange(0, 900));
  });

  _tw(
    'the header reads «N brani in ordine su M» with N = tracks without problems',
    (t) async {
      await _open(
        t,
        complete: true,
        seed: ['UPDATE tracks SET has_cover = 0 WHERE id IN (1, 2)'],
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^3 brani in ordine su 5\.')),
        findsOneWidget,
      );
    },
  );

  _tw('without an initial section every section is closed until tapped', (
    t,
  ) async {
    await _open(t);
    expect(_body(LibraryCheckSection.noCover), findsNothing);
    await t.tap(find.byKey(const ValueKey('check-count-noCover')));
    await _settle(t);
    expect(_body(LibraryCheckSection.noCover), findsOneWidget);
  });

  _tw(
    'same bytes, different titles: hashing groups them (exact) and after «Unisci» the files can be deleted',
    (t) async {
      await _open(
        t,
        section: LibraryCheckSection.duplicates,
        hash: (_) async => 'h',
        files: true,
      );
      expect(_count(t, LibraryCheckSection.duplicates), '1');
      expect(find.byKey(const ValueKey('delete-files')), findsNothing);
      await t.ensureVisible(find.text('Unisci'));
      await t.pumpAndSettle();
      await t.tap(find.text('Unisci'));
      await t.pump(const Duration(milliseconds: 100));
      await _settle(t);
      await _settle(t);
      await pumpUntil(t, () => find.byKey(const ValueKey('delete-files')).evaluate().isNotEmpty);
    },
  );

  _tw('kept file gone: the button counts only what can be deleted', (t) async {
    final h = await _open(
      t,
      section: LibraryCheckSection.duplicates,
      seed: [
        "UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)",
        "UPDATE tracks SET title = 'Twin' WHERE id IN (3, 4)",
      ],
      files: true,
    );
    final dir = _dir;
    Future<List<int>> ids(String where) async => (await t.runAsync(
      () async => [
        for (final r in await h.db.customSelect('SELECT id FROM tracks WHERE $where ORDER BY id').get()) r.read<int>('id'),
      ],
    ))!;
    await _merge(t);
    final kept = (await ids('ignored = 0 AND id <= 4 AND title IN (SELECT title FROM tracks WHERE ignored = 1)')).single;
    await t.runAsync(() => File('${dir.path}/$kept.mp3').delete());
    await _merge(t); // the second merge looks again
    final dropped = (await ids('ignored = 1')).where((id) => (id <= 2) != (kept <= 2)).single;
    final label = 'Elimina anche i file (1, ${formatBytes(dropped * 1000, 'it')})';
    await pumpUntil(t, () => find.text(label).evaluate().isNotEmpty, reason: label);
  });

  _tw('no kept file left: no button, one line says why', (t) async {
    await _open(
      t,
      section: LibraryCheckSection.duplicates,
      seed: ["UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)"],
      files: true,
    );
    final dir = _dir;
    await t.runAsync(() async {
      await File('${dir.path}/1.mp3').delete();
      await File('${dir.path}/2.mp3').delete();
    });
    await _merge(t);
    await pumpUntil(t, () => find.byKey(const ValueKey('delete-files-none')).evaluate().isNotEmpty);
    expect(find.byKey(const ValueKey('delete-files')), findsNothing);
    expect(find.byKey(const ValueKey('delete-files-none')), findsOneWidget);
  });

  _tw('«Non sono duplicati» hides the group and stays hidden', (t) async {
    final h = await _open(
      t,
      section: LibraryCheckSection.duplicates,
      seed: ["UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)"],
    );
    expect(_count(t, LibraryCheckSection.duplicates), '1');
    await t.ensureVisible(find.text('Non sono duplicati'));
    await t.pumpAndSettle();
    await t.tap(find.text('Non sono duplicati'));
    await t.pump(const Duration(milliseconds: 100));
    await _settle(t);
    await _settle(t);
    expect(find.text('Non sono duplicati'), findsNothing);
    expect(await t.runAsync(() => NotDuplicateRepository(h.db).pairs()), isNotEmpty);
    expect(_count(t, LibraryCheckSection.duplicates), '0');
    expect(
      find.byKey(const ValueKey('check-empty-duplicates')),
      findsOneWidget,
    );
  });

  _tw('wide window: the list on the left, the chosen section on the right', (
    t,
  ) async {
    await _open(t, size: const Size(1000, 900));
    // The first section with problems is shown without a tap.
    expect(_body(LibraryCheckSection.missingTags), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('check-count-duplicates')));
    await _settle(t);
    expect(_body(LibraryCheckSection.duplicates), findsOneWidget);
    expect(_body(LibraryCheckSection.missingTags), findsNothing);
  });

  _tw('«Non trovati» is red only above zero', (t) async {
    await _open(t, seed: ["UPDATE tracks SET missing = 1 WHERE title = 'Song 1'"]);
    final h = _h!;
    Color? title() => t.widget<Text>(find.text('Non trovati')).style?.color;
    final error = t.element(find.text('Non trovati')).cc.error;
    expect(title(), error);
    await t.runAsync(() => h.db.customUpdate('UPDATE tracks SET missing = 0', updates: {h.db.tracks}));
    ProviderScope.containerOf(t.element(find.byType(LibraryCheckScreen))).read(libraryCheckActionsProvider).refresh();
    await _settle(t);
    expect(_count(t, LibraryCheckSection.missing), '0');
    expect(title(), isNot(error));
  });

  _tw('duplicates side by side: «Tieni questo» changes the copy that stays', (t) async {
    await _open(
      t,
      section: LibraryCheckSection.duplicates,
      seed: ["UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)"],
    );
    Finder card(int id) => find.byKey(ValueKey('dup-member-$id'));
    Finder has(int id, String text) => find.descendant(of: card(id), matching: find.text(text));
    expect(t.getTopLeft(card(1)).dy, t.getTopLeft(card(2)).dy);
    final kept = has(1, 'Si tiene').evaluate().isNotEmpty ? 1 : 2;
    final other = 3 - kept;
    expect(has(other, 'Si nasconde'), findsOneWidget);
    await t.ensureVisible(find.byKey(ValueKey('dup-keep-$other')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('dup-keep-$other')));
    await t.pump(const Duration(milliseconds: 300));
    expect(has(other, 'Si tiene'), findsOneWidget);
    expect(has(kept, 'Si nasconde'), findsOneWidget);
    expect(Focus.of(t.element(has(other, 'Si tiene'))).hasPrimaryFocus, isTrue, reason: 'focus stays on the card');

    await t.ensureVisible(find.text('Unisci'));
    await t.pumpAndSettle();
    await t.tap(find.text('Unisci'));
    await t.pump(const Duration(milliseconds: 100));
    await _settle(t);
    final rows = await t.runAsync(() => _h!.db.customSelect('SELECT id FROM tracks WHERE ignored = 1').get());
    expect([for (final r in rows!) r.data['id']], [kept], reason: 'exactly the copy not chosen is hidden');
  });

  _tw('the «Identici» badge uses the accent for text', (t) async {
    await _open(
      t,
      section: LibraryCheckSection.duplicates,
      hash: (_) async => 'h',
      colors: const CcColors(
        bg: Color(0xFF100B1A), surface1: Color(0xFF1A1428), surface2: Color(0xFF231B35), surface3: Color(0xFF2E2445),
        accent: Color(0xFFA06BFF), accentSoft: Color(0xFFD9C8FF), onAccent: Color(0xFF000000), text: Color(0xFFFFFFFF),
        textMuted: Color(0xFFBBBBBB), textFaint: Color(0xFF999999), heroBase: Color(0xFF231B35), error: Color(0xFFFF8899),
        accentText: Color(0xFF00FF00),
      ),
    );
    expect(t.widget<Text>(find.text('Identici')).style?.color, const Color(0xFF00FF00));
  });

  _tw('«Non sono duplicati» on the left, «Unisci» on the right; same file names are told apart', (t) async {
    await _open(
      t,
      size: const Size(700, 900), // the test font is wide: both buttons on one line
      section: LibraryCheckSection.duplicates,
      seed: ["UPDATE tracks SET title = 'Same', path = '/m/' || id || '/x.mp3' WHERE id IN (1, 2)"],
    );
    final card = t.getRect(find.byKey(const ValueKey('dup-1,2')));
    final no = t.getRect(find.widgetWithText(TextButton, 'Non sono duplicati'));
    final yes = t.getRect(find.widgetWithText(FilledButton, 'Unisci'));
    expect(no.left, lessThan(card.left + 40));
    expect(yes.right, greaterThan(card.right - 40));
    final infos = [for (final id in [1, 2]) t.widget<IconButton>(find.byKey(ValueKey('dup-info-$id'))).tooltip];
    expect(infos.toSet(), hasLength(2));
  });

  testWidgets('at 200 % text on 360 dp the copies stack and nothing is cut', (t) async {
    await _open(
      t,
      textScale: 2,
      size: const Size(360, 900),
      section: LibraryCheckSection.duplicates,
      seed: ["UPDATE tracks SET title = 'Same' WHERE id IN (1, 2)"],
    );
    final unite = find.text('Unisci');
    await t.scrollUntilVisible(unite, 200, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(
      t.getTopLeft(find.byKey(const ValueKey('dup-member-2'))).dy,
      isNot(t.getTopLeft(find.byKey(const ValueKey('dup-member-1'))).dy),
    );
    await _h!.dispose(t);
  });

  _tw('rows and buttons are at least 48 dp tall', (t) async {
    await _open(t, section: LibraryCheckSection.noCover);
    expect(t.getSize(_primary(1)).height, greaterThanOrEqualTo(48));
    expect(
      t.getSize(find.byKey(const ValueKey('check-more-1'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      t.getSize(find.byKey(const ValueKey('check-search-all'))).height,
      greaterThanOrEqualTo(48),
    );
  });
}
