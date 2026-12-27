import 'dart:async';
import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/providers/free_space_providers.dart';
import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/providers/library_mark_providers.dart';
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider, downloadsProvider, DownloadsNotifier;
import 'package:codecore/services/library/free_space.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/widgets/library_mark.dart';
import 'package:codecore/ui/widgets/library_mark_actions.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/mark_finder.dart';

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

/// Records how a song was saved; `add` can be held open.
class _Adder implements LibraryAdder {
  _Adder([this.hold]);
  final Completer<bool?>? hold;
  final added = <String>[], streamed = <String>[];
  @override
  bool get streaming => false;
  @override
  Future<bool?> add(YtResult r, {String? tag}) {
    added.add(r.id);
    return hold?.future ?? Future.value(false);
  }

  @override
  Future<int?> saveStreamNow(YtResult r) async {
    streamed.add(r.id);
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Counts how often a mark asks a download for its key.
class _Counted extends YtResult {
  _Counted(String id, this.reads) : super(id: id, title: id, channel: 'ch', duration: null);
  final List<int> reads;
  @override
  String get indexKey {
    reads[0]++;
    return super.indexKey;
  }
}

/// A queue that only records: `add` leaves a running item.
class _Downloads extends DownloadsNotifier {
  _Downloads(this.items);
  final List<DownloadItem> items;
  final added = <String>[];
  final cancelled = <int>[];
  @override
  List<DownloadItem> build() => items;
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    added.add(r.id);
    state = [...state, DownloadItem(id: 2, result: r, status: DownloadStatus.downloading)];
    return false;
  }

  @override
  void cancel(int id) => cancelled.add(id);

  @override
  void forgetFailed(Set<String> keys) =>
      state = [for (final d in state) if (d.status != DownloadStatus.failed || !keys.contains(d.result.indexKey)) d];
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
    expect(markIcon(Icons.add_circle_outline_rounded), findsOneWidget);

    await t.tap(find.byType(LibraryMark));
    await t.tap(find.byType(LibraryMark), warnIfMissed: false);
    await settle(t);
    expect((await row(h, _a.id)).saved, isTrue);
    expect((await h.db.select(h.db.tracks).get()), hasLength(1));
    expect(markIcon(Icons.check_circle_outline_rounded), findsOneWidget);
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
    expect((await row(h, _a.id)).isFavorite, isFalse, reason: 'out of the library, the players show no heart');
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

    expect(markIcon(Icons.check_circle_rounded), findsOneWidget);
    final sem = t.ensureSemantics();
    await t.pump();
    final node = t.getSemantics(find.bySemanticsLabel('In Libreria e sul dispositivo'));
    expect(node.flagsCollection.isButton, isFalse);
    final tap = find.descendant(of: find.byType(LibraryMark), matching: find.byType(GestureDetector));
    expect(t.widget<GestureDetector>(tap).onTap, isNull);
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
    expect(markIcon(Icons.check_circle_outline_rounded), findsOneWidget);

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
    expect(markIcon(Icons.error_rounded), findsOneWidget);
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
    final heart = markIcon(Icons.favorite_border_rounded);
    expect(mark, findsOneWidget);
    expect(t.getCenter(mark).dx, lessThan(t.getCenter(heart).dx));
    expect(t.getCenter(mark).dy, t.getCenter(heart).dy);
    await h.dispose(t);
  });

  MarkSubject subject(YtResult r, {List<String>? keys}) => MarkSubject.online(r, keys: keys);
  Widget header(List<MarkSubject> subjects) =>
      LibraryMark(look: MarkLook.header, subjects: subjects, child: const SizedBox.square(dimension: 128));
  Finder badge() => find.descendant(of: find.byType(LibraryMark), matching: find.byType(Icon));

  testWidgets('removing more than one song asks first', (t) async {
    final h = await create(t);
    final repo = StreamRowRepository(h.db);
    await repo.saveStream(_a);
    await repo.saveStream(_b);
    await show(t, h, header([subject(_a), subject(_b)]));
    await t.tap(badge());
    await settle(t);
    expect(find.text('Rimuovere 2 brani dalla libreria?'), findsOneWidget);
    await t.tap(find.text('Annulla'));
    await settle(t);
    expect((await row(h, _a.id)).saved, isTrue);
    await t.tap(badge());
    await settle(t);
    await t.tap(find.text('Rimuovi'));
    await settle(t);
    expect((await row(h, _a.id)).saved, isFalse);
    expect((await row(h, _b.id)).saved, isFalse);
    await h.dispose(t);
  });

  testWidgets('without «Annulla» snackbars even one song asks first', (t) async {
    final h = await create(t);
    await t.runAsync(() => h.store.writeSettings(const AppSettings(showUndoSnackbar: false, storageMode: StorageMode.stream)));
    await StreamRowRepository(h.db).saveStream(_a);
    await show(t, h, online(_a));
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(find.text('Rimuovere 1 brano dalla libreria?'), findsOneWidget);
    expect((await row(h, _a.id)).saved, isTrue);
    await h.dispose(t);
  });

  testWidgets('a file that stays does not take «Annulla» away from the songs removed', (t) async {
    final d = await downloaded(t);
    final repo = StreamRowRepository(d.h.db);
    await repo.saveStream(_b);
    await repo.saveStream(_c);
    final free = _Free(d.h.db, keep: true);
    await show(t, d.h, header([MarkSubject(path: d.track.path), subject(_b), subject(_c)]), extra: [
      downloadIndexProvider.overrideWith((ref) async => d.index),
      freeSpaceServiceProvider.overrideWith((ref) async => free),
    ]);
    await t.tap(badge());
    await settle(t);
    await t.tap(find.text('Rimuovi'));
    await settle(t);
    expect((await row(d.h, _b.id)).saved, isFalse);
    expect(find.textContaining('2 brani rimossi dalla libreria'), findsOneWidget);
    expect(find.textContaining('Il file non è stato rimosso'), findsOneWidget);
    await t.tap(find.widgetWithText(SnackBarAction, 'Annulla'));
    await settle(t);
    expect((await row(d.h, _b.id)).saved, isTrue);
    expect((await row(d.h, _c.id)).saved, isTrue);
    await d.h.dispose(t);
  });

  testWidgets('a row grouping two videos removes the one that is saved', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_b);
    await show(t, h, LibraryMark(subjects: [subject(_a, keys: [_a.indexKey, _b.indexKey])]));
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect((await row(h, _b.id)).saved, isFalse);
    expect(find.text('1 brano rimosso dalla libreria'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the header «+» never downloads, even with one song missing', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_a);
    final adder = _Adder();
    await show(t, h, header([subject(_a), subject(_b)]), extra: [libraryAdderProvider.overrideWithValue(adder)]);
    await t.tap(badge());
    await settle(t);
    expect(adder.streamed, [_b.id]);
    expect(adder.added, isEmpty);
    await h.dispose(t);
  });

  testWidgets('a tap while the save runs does not reach the row underneath', (t) async {
    final h = await create(t);
    final hold = Completer<bool?>();
    var played = 0;
    await show(
      t,
      h,
      InkWell(
        onTap: () => played++,
        child: LibraryMark(subjects: [subject(_a)], child: const SizedBox.square(dimension: 48)),
      ),
      extra: [libraryAdderProvider.overrideWithValue(_Adder(hold))],
    );
    await t.tap(find.byType(LibraryMark));
    await t.pump();
    await t.tap(find.byType(LibraryMark));
    await t.pump();
    expect(played, 0);
    hold.complete(true);
    await settle(t);
    await h.dispose(t);
  });

  testWidgets('the same song twice counts once', (t) async {
    final h = await create(t);
    await show(t, h, header([subject(_a), subject(_a), subject(_b)]));
    await t.tap(badge());
    await settle(t);
    expect(find.text('2 brani aggiunti alla libreria'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a download shows how far it is', (t) async {
    final h = await create(t);
    await show(t, h, online(_a), extra: [
      downloadsProvider.overrideWith(
        () => _Downloads(const [DownloadItem(id: 1, result: _a, status: DownloadStatus.downloading, progress: 0.4)]),
      ),
    ]);
    expect(find.byTooltip('Download al 40%'), findsNothing); // the cover look has no tooltip
    expect(t.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value, 0.4);
    await h.dispose(t);
  });

  testWidgets('a header mark costs one pass over the downloads, not one per song', (t) async {
    final h = await create(t);
    final reads = [0];
    final items = [
      for (var i = 0; i < 200; i++) DownloadItem(id: i, result: _Counted('d$i', reads), status: DownloadStatus.done),
    ];
    await show(t, h, header([for (var i = 0; i < 100; i++) MarkSubject(keys: ['youtube:s$i'])]),
        extra: [downloadsProvider.overrideWith(() => _Downloads(items))]);
    expect(reads[0], lessThan(100 * 200 ~/ 10));
    await h.dispose(t);
  });

  group('the state per download status', () {
    MarkSources sources(DownloadStatus status, {bool saved = false}) => (
      flags: (busy: const {}, failed: const {}),
      paths: const {},
      downloaded: const {},
      saved: {if (saved) _a.indexKey},
      downloads: {_a.indexKey: DownloadItem(id: 1, result: _a, status: status)},
    );
    for (final (status, state) in [
      (DownloadStatus.queued, MarkState.saving),
      (DownloadStatus.downloading, MarkState.saving),
      (DownloadStatus.waitingRetry, MarkState.saving),
      (DownloadStatus.failed, MarkState.error),
      (DownloadStatus.cancelled, MarkState.add),
    ]) {
      test(status.name, () => expect(markStateOf(sources(status), MarkSubject.online(_a)), state));
    }
    test('a failed download wins over the saved row it left behind', () {
      expect(markStateOf(sources(DownloadStatus.failed, saved: true), MarkSubject.online(_a)), MarkState.error);
    });
  });

  testWidgets('a failed download shows the error mark, the tap retries it, «Annulla» keeps the song', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_a);
    final downloads = _Downloads(const [DownloadItem(id: 1, result: _a, status: DownloadStatus.failed)]);
    await show(t, h, header([subject(_a)]), extra: [downloadsProvider.overrideWith(() => downloads)]);
    expect(markIcon(Icons.error_rounded), findsOneWidget);
    await t.tap(badge());
    await settle(t);
    expect(downloads.added, [_a.id]);
    await t.tap(find.text('Annulla'));
    await settle(t);
    expect(downloads.cancelled, contains(2)); // the new job (the failed one ignores it)
    expect((await row(h, _a.id)).saved, isTrue);
    await h.dispose(t);
  });

  testWidgets('an old failed download does not turn a later «+» into a download', (t) async {
    final h = await create(t);
    final downloads = _Downloads(const [
      DownloadItem(id: 1, result: _a, status: DownloadStatus.failed),
      DownloadItem(id: 3, result: _a, status: DownloadStatus.cancelled),
    ]);
    await show(t, h, online(_a), extra: [downloadsProvider.overrideWith(() => downloads)]);
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(downloads.added, isEmpty);
    expect((await row(h, _a.id)).saved, isTrue);
    await h.dispose(t);
  });

  testWidgets('removing a song forgets its failed download, the mark goes back to «+»', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_a);
    final downloads = _Downloads(const [DownloadItem(id: 1, result: _a, status: DownloadStatus.failed)]);
    await show(t, h, online(_a), extra: [downloadsProvider.overrideWith(() => downloads)]);
    final context = t.element(find.byType(LibraryMark));
    unawaited(removeFromLibraryMark(context, [MarkSubject.online(_a)]));
    await settle(t);
    expect(markIcon(Icons.add_circle_outline_rounded), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('«Annulla» cancels the download the «+» started', (t) async {
    final h = await Harness.create(t);
    final downloads = _Downloads(const []);
    await show(t, h, online(_a), extra: [downloadsProvider.overrideWith(() => downloads)]);
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(downloads.added, [_a.id]);
    await t.tap(find.text('Annulla'));
    await settle(t);
    expect(downloads.cancelled, [2]);
    expect((await row(h, _a.id)).saved, isFalse);
    await h.dispose(t);
  });

  testWidgets('without «Annulla» snackbars the «+» offers none', (t) async {
    final h = await create(t);
    await t.runAsync(() => h.store.writeSettings(const AppSettings(showUndoSnackbar: false, storageMode: StorageMode.stream)));
    await show(t, h, online(_a));
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    expect(find.text('Aggiunto alla libreria'), findsOneWidget);
    expect(find.text('Annulla'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a file in the download index with no library row keeps the song saved', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_a);
    final dir = tempDir('mark_');
    final file = File('${dir.path}/a.m4a')..writeAsStringSync('a');
    final index = DownloadIndex(File('${dir.path}/downloads.json'));
    await t.runAsync(() => index.add(_a.id, file.path));
    await show(t, h, online(_a), extra: [
      downloadIndexProvider.overrideWith((ref) async => index),
      freeSpaceServiceProvider.overrideWith((ref) async => _Free(h.db)),
    ]);
    await t.tap(find.byType(LibraryMark));
    await settle(t);
    await t.tap(find.text('Rimuovi'));
    await settle(t);
    expect((await row(h, _a.id)).saved, isTrue);
    expect(find.textContaining('Il file non è stato rimosso'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a radio in the queue has no mark', (t) async {
    final h = await create(t, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single.copyWith(id: -5);
    await show(t, h, TrackMark(track: track, child: const SizedBox.square(dimension: 48)));
    expect(find.byType(LibraryMark), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a song owned as a file, and a read-only mark, take no tap', (t) async {
    final h = await create(t);
    await StreamRowRepository(h.db).saveStream(_b);
    await show(t, h, Column(children: [
      LibraryMark(subjects: [MarkSubject.online(_a, owned: true)], child: const SizedBox.square(dimension: 48)),
      LibraryMark(readOnly: true, subjects: [subject(_b)], child: const SizedBox.square(dimension: 48)),
    ]));
    expect(markIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(markIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    for (final g in t.widgetList<GestureDetector>(find.byType(GestureDetector))) {
      expect(g.onTap, isNull);
    }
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
