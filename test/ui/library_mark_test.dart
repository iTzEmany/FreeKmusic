import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/providers/free_space_providers.dart';
import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/providers/library_mark_providers.dart';
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/library/free_space.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/widgets/library_mark.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

/// «Libera spazio» without files: the row becomes a saved stream, as the real one leaves it; [keep]
/// leaves the file there. (The real service is covered by `free_space_test`.)
class _Free implements FreeSpaceService {
  _Free(this.db, {this.keep = false});
  final AppDatabase db;
  final bool keep;
  final asked = <int>[];

  @override
  Future<FreeSpaceReport> freeSpace(Iterable<int> ids) async {
    asked.addAll(ids);
    if (keep) return const FreeSpaceReport(freedIds: [], failedIds: [], freedBytes: 0);
    for (final id in ids) {
      await (db.update(db.tracks)..where((x) => x.id.equals(id))).write(
        const TracksCompanion(kind: Value(2), saved: Value(true), path: Value('stream:youtube:aaaaaaaaaaa')),
      );
    }
    return FreeSpaceReport(freedIds: ids.toList(), failedIds: const [], freedBytes: 1);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FailingAdder implements LibraryAdder {
  var calls = 0;
  @override
  bool get streaming => true;
  @override
  Future<bool?> add(YtResult r, {String? tag}) async {
    calls++;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _a = YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'ch', duration: null, artists: ['X']);
const _b = YtResult(id: 'bbbbbbbbbbb', title: 'B', channel: 'ch', duration: null, artists: ['X']);
const _c = YtResult(id: 'ccccccccccc', title: 'C', channel: 'ch', duration: null, artists: ['X']);

/// Not `pumpAndSettle`: the ring of a snackbar animates until the snackbar closes.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  Future<Harness> create(WidgetTester t, {int tracks = 0}) => Harness.create(t, tracks: tracks, streamDefault: true);

  /// The mark in a page that can be left ([page] false) while the snackbar stays.
  Future<ValueNotifier<bool>> show(WidgetTester t, Harness h, Widget mark, {List<Override> extra = const []}) async {
    final page = ValueNotifier(true);
    addTearDown(page.dispose);
    await h.pump(
      t,
      Scaffold(
        body: Center(
          child: ValueListenableBuilder(valueListenable: page, builder: (_, on, _) => on ? mark : const SizedBox()),
        ),
      ),
      extraOverrides: extra,
    );
    await t.pumpAndSettle();
    return page;
  }

  Future<Track> row(Harness h, String id) async =>
      (await StreamRowRepository(h.db).streamRow('youtube:$id'))!;

  Widget online(YtResult r) => LibraryMark(subjects: [MarkSubject.online(r)]);

  testWidgets('«+» saves once however fast it is tapped, «Annulla» takes it back after the page is gone', (t) async {
    final h = await create(t);
    final page = await show(t, h, online(_a));
    expect(find.byIcon(Icons.add_circle_outline_rounded), findsOneWidget);

    await t.tap(find.byType(LibraryMark));
    await t.tap(find.byType(LibraryMark), warnIfMissed: false);
    await settle(t);
    expect((await row(h, _a.id)).saved, isTrue);
    expect((await h.db.select(h.db.tracks).get()), hasLength(1));
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    expect(find.text('Aggiunto alla libreria'), findsOneWidget);

    page.value = false;
    await settle(t);
    await t.tap(find.text('Annulla'));
    await settle(t);
    expect((await row(h, _a.id)).saved, isFalse);
    await h.dispose(t);
  });

  testWidgets('the check removes a stream; «Annulla» gives back the heart, the playlist and the listens', (t) async {
    final h = await create(t);
    final repo = StreamRowRepository(h.db);
    final id = (await repo.saveStream(_a))!;
    await (h.db.update(h.db.tracks)..where((x) => x.id.equals(id))).write(const TracksCompanion(isFavorite: Value(true), playCount: Value(3)));
    final playlists = PlaylistRepository(h.db);
    final list = await playlists.create('Lista');
    await playlists.addStreamTracks(list, [id]);
    final before = await row(h, _a.id);
    final page = await show(t, h, online(_a));

    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect((await row(h, _a.id)).saved, isFalse);
    expect(find.text('1 brano rimosso dalla libreria'), findsOneWidget);

    page.value = false;
    await settle(t);
    await t.tap(find.text('Annulla'));
    await settle(t);
    expect(await row(h, _a.id), before);
    expect(await h.db.select(h.db.playlistTracks).get(), hasLength(1));
    await h.dispose(t);
  });

  testWidgets('a file of the user is a mark only: nothing to tap, not a button for the screen reader', (t) async {
    final h = await create(t, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single;
    await show(t, h, TrackMark(track: track, child: const SizedBox.square(dimension: 48)));

    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    final sem = t.ensureSemantics();
    await t.pump();
    final node = t.getSemantics(find.bySemanticsLabel('In Libreria e sul dispositivo'));
    expect(node.flagsCollection.isButton, isFalse);
    expect(find.descendant(of: find.byType(LibraryMark), matching: find.byType(GestureDetector)), findsNothing);
    sem.dispose();
    await h.dispose(t);
  });

  Future<({Harness h, Track track, DownloadIndex index})> downloaded(WidgetTester t) async {
    final h = await create(t, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single;
    final dir = tempDir('mark_');
    final index = DownloadIndex(File('${dir.path}/downloads.json'));
    await t.runAsync(() => index.add('aaaaaaaaaaa', track.path));
    return (h: h, track: track, index: index);
  }

  for (final (confirm, keep) in [(false, false), (true, false), (true, true)]) {
    testWidgets('a downloaded file asks first (confirm $confirm, file kept $keep)', (t) async {
      final d = await downloaded(t);
      final free = _Free(d.h.db, keep: keep);
      await show(
        t,
        d.h,
        TrackMark(track: d.track, child: const SizedBox.square(dimension: 48)),
        extra: [
          downloadIndexProvider.overrideWith((ref) async => d.index),
          freeSpaceServiceProvider.overrideWith((ref) async => free),
        ],
      );

      await t.tap(find.byType(LibraryMark));
      await settle(t);
      expect(find.text('Rimuovere anche il file?'), findsOneWidget);
      expect(free.asked, isEmpty);
      await t.tap(find.text(confirm ? 'Rimuovi' : 'Annulla'));
      await settle(t);

      final now = (await d.h.db.select(d.h.db.tracks).get()).single;
      if (!confirm || keep) {
        expect(now, d.track);
        expect(free.asked, confirm ? [d.track.id] : isEmpty);
        if (keep) expect(find.textContaining('Il file non è stato rimosso'), findsOneWidget);
      } else {
        expect(free.asked, [d.track.id]);
        expect(now.saved, isFalse);
        await t.tap(find.text('Annulla'));
        await settle(t);
        expect((await d.h.db.select(d.h.db.tracks).get()).single.saved, isTrue);
      }
      await d.h.dispose(t);
    });
  }

  testWidgets('the header «+» shows the part already saved, saves the rest, and undoes only that', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_a);
    await show(
      t,
      h,
      LibraryMark(
        look: MarkLook.header,
        subjects: [for (final r in [_a, _b, _c]) MarkSubject.online(r)],
        child: const SizedBox.square(dimension: 128),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byTooltip('Aggiungi i 2 brani mancanti alla libreria'), findsOneWidget);

    await t.tap(find.byIcon(Icons.add_rounded));
    await settle(t);
    expect(find.text('2 brani aggiunti alla libreria'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);

    await t.tap(find.text('Annulla'));
    await settle(t);
    expect((await row(h, _a.id)).saved, isTrue);
    expect((await row(h, _b.id)).saved, isFalse);
    expect((await row(h, _c.id)).saved, isFalse);
    await h.dispose(t);
  });

  testWidgets('a failed save shows the error mark, and a tap tries again', (t) async {
    final h = await create(t);
    final adder = _FailingAdder();
    await show(t, h, online(_a), extra: [libraryAdderProvider.overrideWithValue(adder)]);
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(adder.calls, 2);
    await h.dispose(t);
  });

  testWidgets('player: a song has its mark at the left of the heart', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await t.runAsync(() async {
      final row = (await h.db.select(h.db.tracks).get()).single;
      await h.handler.playQueue([QueueId(row.id)], 0);
    });
    await h.pump(t, const NowPlayingScreen());
    await settle(t);
    final mark = find.descendant(of: find.byType(NowPlayingScreen), matching: find.byType(LibraryMark));
    final heart = find.byIcon(Icons.favorite_border_rounded);
    expect(mark, findsOneWidget);
    expect(t.getCenter(mark).dx, lessThan(t.getCenter(heart).dx));
    expect(t.getCenter(mark).dy, t.getCenter(heart).dy);
    await h.dispose(t);
  });

  testWidgets('episodes have no mark', (t) async {
    final h = await create(t, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single.copyWith(kind: 1);
    await show(t, h, TrackMark(track: track, child: const SizedBox.square(dimension: 48)));
    expect(find.byType(LibraryMark), findsNothing);
    await h.dispose(t);
  });
}
