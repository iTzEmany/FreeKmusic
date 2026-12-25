import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/library_check_providers.dart' show libraryCheckSummaryProvider;
import 'package:codecore/providers/memory_providers.dart';
import 'package:codecore/ui/screens/settings/cleanup_tiles.dart' show cleanupTiles;
import 'package:codecore/providers/playlist_delete_providers.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheUsedProvider;
import 'package:codecore/services/memory/app_data.dart';
import 'package:codecore/services/memory/disk_space.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/ui/screens/memory/memory_ring.dart';
import 'package:codecore/ui/screens/memory/memory_screen.dart';
import 'package:codecore/ui/screens/memory/memory_widgets.dart' show WeightRow;
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/core/text/format_utils.dart';
import 'dart:io';

import 'package:codecore/providers/library_providers.dart' show safeTagWriterProvider;
import 'package:codecore/services/tags/safe_tag_writer.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/memory_fakes.dart';
import '../support/temp_dir.dart';

class _NoTags implements TagReader, TagWriter {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => const TagInfo();
  @override
  bool supports(String format) => false;
  @override
  Future<void> write(String path, TagChanges c) async {}
}

class _CountingStore extends TagBackupStore {
  _CountingStore() : super(Directory.systemTemp);
  int cleared = 0;

  @override
  Future<void> clearAll() async => cleared++;
}

void main() {
  late Harness h;
  late FakeMemoryActions actions;

  /// 38.4 GB of music: one big FLAC and six 10 MB mp3 (7 heavy tracks), a
  /// playlist holding the FLAC.
  Future<void> open(
    WidgetTester tester, {
    DiskSpace? disk,
    Size size = const Size(400, 5000),
    double textScale = 1,
    String playlistName = 'Gym',
    Future<void> Function(AppDatabase db)? extraSeed,
    List<Override> extra = const [],
    List<AppDataItem> moreAppData = const [],
    Widget screen = const MemoryScreen(),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    actions = FakeMemoryActions();
    await tester.runAsync(
      () => () async {
        await seedMemory(h.db, playlistName: playlistName);
        await extraSeed?.call(h.db);
      }(),
    );
    await h.pump(
      tester,
      screen,
      textScale: textScale,
      extraOverrides: [...memoryOverrides(actions, disk, moreAppData: moreAppData), ...extra],
    );
    // The providers read the in-memory database for real.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('formatBytes writes the decimal comma by locale', (tester) async {
    expect(formatBytes(1610612736, 'it'), '1,5 GB');
    expect(formatBytes(1610612736, 'en'), '1.5 GB');
    expect(formatBytes(128 * gb, 'it'), '128 GB');
    expect(formatBytes(1048575, 'it'), '1,0 MB');
  });

  testWidgets('the ring shows the music, the free space and the legend', (
    tester,
  ) async {
    await open(tester, disk: memoryDisk);
    final ring = find.byType(MemoryRing);
    expect(
      find.descendant(of: ring, matching: find.text('38,4 GB')),
      findsOneWidget,
    );
    expect(find.text('11,2 GB liberi su 128 GB'), findsOneWidget);
    expect(find.text('Libero'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('without the disk size: the unavailable note and no legend', (
    tester,
  ) async {
    await open(tester);
    expect(
      find.descendant(
        of: find.byType(MemoryRing),
        matching: find.text('38,4 GB'),
      ),
      findsOneWidget,
    );
    expect(find.text('Non disponibile'), findsOneWidget);
    expect(find.text('Libero'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a playlist pending deletion has no row, committed or undone', (tester) async {
    await open(tester, disk: memoryDisk);
    final c = ProviderScope.containerOf(tester.element(find.byType(MemoryScreen)));
    final id = (await tester.runAsync(() => c.read(memoryBreakdownProvider.future)))!.playlists.firstWhere((g) => g.playlist != null).playlist!.id;
    final ref = PlaylistRef(PlaylistKind.normal, id);
    final pending = c.read(pendingPlaylistDeletesProvider.notifier);
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    pending.request(ref);
    await settle();
    expect(find.text('Gym'), findsNothing);
    pending.undo(ref);
    await settle();
    expect(find.text('Gym'), findsOneWidget);
    pending.request(ref);
    await tester.runAsync(() => pending.commit(ref));
    await settle();
    expect(find.text('Gym'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the Formati block swaps the list below', (tester) async {
    await open(tester, disk: memoryDisk);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('FLAC'), findsNothing);
    await tester.tap(find.text('Formati'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'a folder row reads name, path, count and size, and fits at double text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await open(
        tester,
        disk: memoryDisk,
        textScale: 2,
        extraSeed: (db) async {
          final f = await db
              .into(db.folders)
              .insert(FoldersCompanion.insert(path: '/m/Rock', addedAt: 1));
          await (db.update(db.tracks)..where((t) => t.title.equals('Heavy 0')))
              .write(TracksCompanion(folderId: Value(f)));
        },
      );
      await tester.tap(find.text('Cartelle'));
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      final row = find.bySemanticsLabel(RegExp('Apri la cartella'));
      expect(row, findsOneWidget);
      final label = tester.getSemantics(row).label;
      expect(label, contains('/m/Rock'));
      expect(label, contains('1 brano'));
      expect(label, contains('10,0 MB'));
      semantics.dispose();
      await h.dispose(tester);
    },
  );

  testWidgets('small app data is not listed, there is a note and never 0 B', (
    tester,
  ) async {
    await open(tester, disk: memoryDisk);
    expect(find.text('Copertine'), findsOneWidget);
    expect(find.text('Cache'), findsOneWidget);
    expect(find.text('Libreria'), findsOneWidget);
    expect(find.text('Backup dei tag'), findsNothing);
    expect(find.text('Registro'), findsNothing);
    expect(find.text('I dati sotto 1 MB non sono elencati.'), findsOneWidget);
    final zero = find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').endsWith(' 0 B'),
    );
    expect(zero, findsNothing);
    await h.dispose(tester);
  });

  Future<void> clearRow(WidgetTester tester, String title) async {
    final row = find.ancestor(of: find.text(title), matching: find.byType(WeightRow));
    await tester.ensureVisible(row);
    await tester.tap(find.descendant(of: row, matching: find.text('Svuota')));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> confirm(WidgetTester tester, String button) async {
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(button)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('each cache row clears only its cache, after the confirmation', (tester) async {
    await open(tester, disk: memoryDisk);
    await clearRow(tester, 'Cache generale');
    expect(find.textContaining('scaricati di nuovo'), findsOneWidget);
    expect(actions.calls, 0);
    await confirm(tester, 'Svuota');
    expect((actions.calls, actions.coverCalls, actions.streamCalls), (1, 0, 0));
    expect(find.text('Liberati 5,0 MB'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await clearRow(tester, 'Copertine');
    expect(find.textContaining('ricreate alla prossima scansione'), findsOneWidget);
    await confirm(tester, 'Svuota');
    expect((actions.calls, actions.coverCalls, actions.streamCalls), (1, 1, 0));
    await tester.pump(const Duration(seconds: 5));
    await clearRow(tester, 'Brani in streaming');
    expect(find.textContaining('scaricati di nuovo quando li riascolti'), findsOneWidget);
    await confirm(tester, 'Svuota');
    expect((actions.calls, actions.coverCalls, actions.streamCalls), (1, 1, 1));
    await h.dispose(tester);
  });

  testWidgets('cancelling the confirmation clears nothing', (tester) async {
    await open(tester, disk: memoryDisk);
    for (final t in ['Cache generale', 'Copertine', 'Brani in streaming']) {
      await clearRow(tester, t);
      await confirm(tester, 'Annulla');
    }
    expect((actions.calls, actions.coverCalls, actions.streamCalls), (0, 0, 0));
    await h.dispose(tester);
  });

  testWidgets('Copie dei tag: confirm deletes them, cancel keeps them', (tester) async {
    final store = _CountingStore();
    await open(tester, disk: memoryDisk, extra: [
      safeTagWriterProvider.overrideWith(
        (ref) async => SafeTagWriter(writer: _NoTags(), reader: _NoTags(), workDir: Directory.systemTemp, backups: store),
      ),
    ]);
    await clearRow(tester, 'Copie dei tag');
    expect(find.text('Eliminare le copie dei tag?'), findsOneWidget);
    await confirm(tester, 'Annulla');
    expect(store.cleared, 0);
    await clearRow(tester, 'Copie dei tag');
    await confirm(tester, 'Svuota');
    expect(store.cleared, 1);
    expect(find.text('Copie dei tag eliminate'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Copia prima del ripristino: listed with its size, confirm deletes it, nothing listed without it (F-316)', (tester) async {
    final dir = tempDir();
    final db = File('${dir.path}/codecore.sqlite');
    final copy = File('${db.path}.before-restore')..writeAsBytesSync(List.filled(3 * 1024 * 1024, 1));
    final paths = AppDataPaths(
      covers: Directory('${dir.path}/c'), database: db, jam: Directory('${dir.path}/j'), theme: Directory('${dir.path}/t'),
      tagBackups: Directory('${dir.path}/tb'), searchCache: File('${dir.path}/s'), catalogCache: File('${dir.path}/k'), log: File('${dir.path}/l'),
    );
    expect(paths.beforeRestoreFiles.first, copy.path);
    await open(tester, disk: memoryDisk, moreAppData: [const AppDataItem(AppDataKind.beforeRestore, 3 * mb)], extra: [
      appDataPathsProvider.overrideWith((ref) async => paths),
    ]);
    expect(find.text('Copia prima del ripristino'), findsOneWidget);
    await clearRow(tester, 'Copia prima del ripristino');
    expect(find.text('Eliminare la copia di prima del ripristino?'), findsOneWidget);
    await confirm(tester, 'Annulla');
    expect(copy.existsSync(), isTrue);
    await clearRow(tester, 'Copia prima del ripristino');
    await confirm(tester, 'Svuota');
    expect(copy.existsSync(), isFalse);
    expect(find.text('Copia eliminata'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('without a copy of the database before a restore the row is not there', (tester) async {
    await open(tester, disk: memoryDisk);
    expect(find.text('Copia prima del ripristino'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('Statistiche opens from Memoria', (tester) async {
    await open(tester, disk: memoryDisk);
    await tester.ensureVisible(find.text('Statistiche'));
    await tester.tap(find.text('Statistiche'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(StatsScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Mostra tutti expands the five heaviest tracks in place', (
    tester,
  ) async {
    await open(tester, disk: memoryDisk);
    final rows = find.textContaining(RegExp(r'^(Heavy \d|Big Flac)$'));
    expect(rows, findsNWidgets(5));
    await tester.tap(find.text('Mostra tutti'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rows, findsNWidgets(7));
    expect(find.text('Mostra tutti'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('wide window: ring column on the left, no exceptions', (
    tester,
  ) async {
    await open(tester, disk: memoryDisk, size: const Size(1200, 1400));
    expect(find.byType(MemoryRing), findsOneWidget);
    expect(find.text('Strumenti'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets(
    'the Arricchimento row shows the size and detail, with no button',
    (tester) async {
      await open(tester, disk: memoryDisk);
      expect(find.textContaining('Arricchimento'), findsNothing);
      await tester.runAsync(() async {
        await (h.db.update(h.db.tracks)).write(
          TracksCompanion(
            lyricsPlain: Value('a' * (2 * 1024 * 1024)),
            curiosities: const Value('b'),
          ),
        );
      });
      // The page reads it again when the tab is reopened or pulled.
      final ctx = tester.element(find.byType(MemoryScreen));
      ProviderScope.containerOf(ctx).invalidate(enrichmentBytesProvider);
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Arricchimento: '), findsOneWidget);
      expect(find.textContaining('Testi '), findsOneWidget);
      expect(find.textContaining('curiosità'), findsOneWidget);
      expect(find.textContaining('crediti'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Arricchimento'),
        findsNothing,
      );
      await h.dispose(tester);
    },
  );

  // cambiato nella fase 235: «Apri» is only an icon with a tooltip, no «apri» text;
  // the row keeps the Semantics label.
  testWidgets('folder row: icon-only «Apri» with a tooltip, the row reads as a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, disk: memoryDisk, extraSeed: (db) async {
      final f = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m/Rock', addedAt: 1));
      await (db.update(db.tracks)..where((t) => t.title.equals('Heavy 0'))).write(TracksCompanion(folderId: Value(f)));
    });
    await tester.tap(find.text('Cartelle'));
    await tester.pump(const Duration(milliseconds: 400));
    final row = find.ancestor(of: find.text('/m/Rock'), matching: find.byType(WeightRow));
    expect(find.descendant(of: row, matching: find.text('apri')), findsNothing);
    expect(find.descendant(of: row, matching: find.byTooltip(RegExp('^Apri la cartella Rock'))), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel(RegExp('Apri la cartella')));
    expect(node, matchesSemantics(isButton: true, hasTapAction: true, label: node.label));
    expect(node.label, startsWith('Apri la cartella Rock nel file manager. /m/Rock'));
    semantics.dispose();
    await h.dispose(tester);
  });

  // «Svuota» stays a TextButton with no tooltip, disabled at 0 bytes (under the size since phase 254).
  testWidgets('«Svuota» has no tooltip and is disabled at 0 bytes', (tester) async {
    await open(tester, disk: memoryDisk, screen: ProviderScope(overrides: [streamCacheUsedProvider.overrideWith((ref) async => 0)], child: const MemoryScreen()));
    Finder button(String title) => find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(WeightRow)),
      matching: find.byType(TextButton),
    );
    final empty = button('Brani in streaming');
    await tester.ensureVisible(empty);
    expect(tester.widget<TextButton>(empty).onPressed, isNull);
    expect(tester.widget<TextButton>(button('Cache generale')).onPressed, isNotNull);
    expect(find.descendant(of: find.byType(WeightRow), matching: find.byType(Tooltip)), findsNothing);
    expect(find.descendant(of: empty, matching: find.text('Svuota')), findsOneWidget);
    await h.dispose(tester);
  });

  // cambiato nella fase 254: the action sits under the size, which always ends on the same edge.
  testWidgets('sizes share the right edge on cache, app data and folder rows; actions are 48 dp', (tester) async {
    await open(tester, disk: memoryDisk, extraSeed: (db) async {
      final f = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m/Rock', addedAt: 1));
      await (db.update(db.tracks)..where((t) => t.title.equals('Heavy 0'))).write(TracksCompanion(folderId: Value(f)));
    });
    await tester.tap(find.text('Cartelle'));
    await tester.pump(const Duration(milliseconds: 400));
    double edge(String title) {
      final row = find.ancestor(of: find.text(title), matching: find.byType(WeightRow));
      final size = find.descendant(of: row, matching: find.textContaining(RegExp(r'\d (B|KB|MB|GB)$')));
      return tester.getTopRight(size.first).dx;
    }

    final cache = edge('Cache generale');
    expect(edge('Libreria'), cache);
    expect(edge('/m/Rock'), cache);
    final actions = find.descendant(
      of: find.byType(WeightRow),
      matching: find.byWidgetPredicate((w) => w is TextButton || w is IconButton),
    );
    expect(actions, findsWidgets);
    final folder = find.ancestor(of: find.text('/m/Rock'), matching: find.byType(WeightRow));
    expect(find.descendant(of: folder, matching: find.byType(IconButton)), findsOneWidget);
    for (final b in actions.evaluate()) {
      final s = tester.getSize(find.byWidget(b.widget));
      expect(s.width, greaterThanOrEqualTo(48));
      expect(s.height, greaterThanOrEqualTo(48));
    }
    await h.dispose(tester);
  });

  // cambiato nella fase 235: Strumenti lists Statistiche and one «Controllo libreria».
  testWidgets('Strumenti lists Statistiche and one Controllo libreria', (tester) async {
    await open(tester, disk: memoryDisk);
    expect(find.text('Strumenti'), findsOneWidget);
    for (final t in ['Statistiche', 'Controllo libreria']) {
      expect(find.text(t), findsOneWidget);
    }
    for (final t in ['Duplicati', 'Brani non trovati']) {
      expect(find.text(t), findsNothing);
    }
    await h.dispose(tester);
  });

  // cambiato nella fase 235: a format row opens its tracks (onTap + chevron).
  testWidgets('format rows are tappable and count hidden tracks', (tester) async {
    await open(tester, disk: memoryDisk, extraSeed: (db) async {
      // A hidden (merged-away) mp3 still takes space: the Memory row counts it.
      await (db.update(db.tracks)..where((t) => t.title.equals('Heavy 0'))).write(const TracksCompanion(ignored: Value(true)));
    });
    await tester.tap(find.text('Formati'));
    await tester.pump(const Duration(milliseconds: 400));
    WeightRow row(String t) => tester.widget<WeightRow>(find.ancestor(of: find.text(t), matching: find.byType(WeightRow)));
    expect(row('FLAC').onTap, isNotNull);
    expect(row('MP3').onTap, isNotNull);
    expect((row('FLAC').subtitle, row('FLAC').bytes), ('1 brano', 41231686042 - 6 * 10 * mb));
    expect((row('MP3').subtitle, row('MP3').bytes), ('6 brani', 6 * 10 * mb));
    await h.dispose(tester);
  });

  testWidgets('opening Memoria never starts the library check scan', (tester) async {
    var scans = 0;
    await open(tester, disk: memoryDisk, extra: [
      libraryCheckSummaryProvider.overrideWith((ref) async {
        scans++;
        return (total: 1, withProblem: 0);
      }),
    ]);
    expect(find.text('Controllo libreria'), findsOneWidget);
    expect(scans, 0);
    await h.dispose(tester);
  });

  testWidgets('opening Settings › Pulizia never starts the library check scan', (tester) async {
    var scans = 0;
    h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(body: Consumer(builder: (c, r, _) => ListView(children: cleanupTiles(c, r)))),
      extraOverrides: [
        libraryCheckSummaryProvider.overrideWith((ref) async {
          scans++;
          return (total: 1, withProblem: 0);
        }),
      ],
    );
    await tester.pump();
    expect(find.text('Controllo libreria'), findsOneWidget);
    expect(scans, 0);
    await h.dispose(tester);
  });
}
