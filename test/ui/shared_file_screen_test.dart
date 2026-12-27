import 'dart:async';

import 'package:codecore/core/online/yt_types.dart' show YtResult;

import 'package:codecore/data/repositories/stream_row_repository.dart' show StreamRowRepository;
import 'package:codecore/providers/database_providers.dart' show streamRowRepositoryProvider;
import 'package:codecore/ui/screens/online/shared_playlist_view.dart' show SharedPlaylistView;
import 'package:codecore/core/share/share_fragment.dart' show SharedRow;
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/services/online/catalog/external_collection.dart' show TrackReadyLibrary;
import 'package:codecore/ui/screens/online/shared_playlist_rows.dart' show SharedPlaylistRow;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show isLibraryTrack;
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/issue_providers.dart' show linkOpenerProvider;
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/providers/nav_providers.dart' show searchHasMusicProvider;
import 'package:codecore/services/share/shared_m3u8_reader.dart';
import 'package:codecore/ui/screens/online/shared_file_screen.dart';
import 'package:codecore/ui/screens/online/shared_page_parts.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart' show ytmSong;
import '../support/shared_page_fakes.dart';
import '../support/wait_until.dart';

class _LibTrack implements Track {
  @override
  int get id => 1;
  @override
  String get title => 'Sera sul molo';
  @override
  String? get artist => 'Una artista con un nome davvero molto molto lungo e mai finito';
  @override
  int get durationMs => 221000;
  @override
  int get kind => 0;
  @override
  String get path => '/m/sera.mp3';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _file = SharedM3u8('Serate d’autunno', [
  SharedM3u8Row(title: 'Sera sul molo', artist: 'Marea Alta', seconds: 221, videoId: 'abcdefghijk', meta: TrackMeta(year: 2020, genre: 'Pop', lyricsPlain: 'testo uno')),
  SharedM3u8Row(title: 'Neon e pioggia', artist: 'Kenji', seconds: 242, videoId: 'lmnopqrstuv', meta: TrackMeta(lyricsPlain: 'testo due')),
  SharedM3u8Row(title: 'Casa di vetro', artist: 'Ilaria', seconds: 198, videoId: 'wxyzabcdefg'),
]);

class _GatedRows extends StreamRowRepository {
  _GatedRows(super.db);
  final entered = Completer<void>(), open = Completer<void>();
  @override
  Future<int> ensureStreamRow(YtResult r) async {
    if (!entered.isCompleted) entered.complete();
    await open.future;
    return super.ensureStreamRow(r);
  }
}

void main() {
  late Harness h;
  late SharedYt yt;
  late FakeNet net;

  Future<void> open(WidgetTester t, {double scale = 1, bool youtube = true, bool online = true, bool hold = false, double height = 900, double width = 400, bool music = true, Set<String> gone = const {}}) async {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt()..gone.addAll(gone);
    if (hold) yt.hold();
    net = FakeNet(online);
    await h.pump(
      t,
      const SharedFileScreen(_file, fileName: 'serate.m3u8', from: 'Download'),
      textScale: scale,
      colors: CcColors.notte,
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(SharedCtrl()),
        networkProbeProvider.overrideWithValue(net),
        linkOpenerProvider.overrideWithValue(FakeOpener()),
        sharedYoutubeProvider.overrideWithValue(youtube),
        searchHasMusicProvider.overrideWithValue(music),
      ],
    );
  }

  Finder pill(String label) => find.widgetWithText(SharedPill, label);
  Future<List<Track>> tracks(WidgetTester t) => t.runAsync(() => h.db.select(h.db.tracks).get()).then((v) => v!);

  testWidgets('file page: chip, bar, Importa; one tap imports, lyrics land in the rows, message says the count', (t) async {
    final sem = t.ensureSemantics();
    await open(t, hold: true);
    expect(find.text('File ricevuto'), findsOneWidget);
    expect(find.text('serate.m3u8'), findsOneWidget);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(find.text('Salva'), findsNothing);
    expect(t.getSemantics(pill('Importa')), isSemantics(label: 'Importa', isButton: true, hasEnabledState: true, isEnabled: true));
    yt.gone.add('wxyzabcdefg');
    await t.tap(pill('Importa'));
    await t.pump();
    yt.release();
    await pumpUntil(t, () => find.textContaining('Playlist importata').evaluate().isNotEmpty);
    expect(find.text('Playlist importata: 2 brani su 3'), findsOneWidget);
    expect(find.text('Apri'), findsOneWidget);
    expect(find.text('Importata'), findsOneWidget);
    expect(find.textContaining('2 brani su 3 pronti.', findRichText: true), findsOneWidget);
    expect(find.textContaining('Il file porta anche i testi di 2 brani: restano con la playlist.', findRichText: true), findsOneWidget);
    expect(find.textContaining('File ricevuto da «Download»'), findsOneWidget);
    final ts = await tracks(t);
    expect({for (final x in ts) x.lyricsPlain}, containsAll(['testo uno', 'testo due']));
    expect(ts.firstWhere((x) => x.lyricsPlain == 'testo uno').genre, 'Pop');
    // The imported rows are library tracks, not just playlist shadow rows (245.5).
    expect(ts.where((x) => x.lyricsPlain != null).every(isLibraryTrack), isTrue);
    expect((await t.runAsync(() => h.db.select(h.db.playlists).get()))!.map((p) => p.name), ['Serate d’autunno']);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('rows already saved in the library say «In libreria», are not looked up online, and re-import adds no duplicate rows', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    net = FakeNet(true);
    final repo = StreamRowRepository(h.db);
    await t.runAsync(() async {
      for (final id in ['abcdefghijk', 'lmnopqrstuv', 'wxyzabcdefg']) {
        final key = (await repo.ensureStreamRow(ytmSong(id, 'Found $id', artist: 'A', seconds: 200)));
        await repo.setSaved('youtube:$id', true);
        expect(key, isPositive);
      }
    });
    // Build the page again for the same file, on the DB that already holds the saved rows.
    await h.pump(t, const SharedFileScreen(_file, fileName: 'serate.m3u8'), extraOverrides: [
      youtubeServiceProvider.overrideWithValue(yt),
      playerControllerProvider.overrideWithValue(SharedCtrl()),
      networkProbeProvider.overrideWithValue(net),
      linkOpenerProvider.overrideWithValue(FakeOpener()),
      sharedYoutubeProvider.overrideWithValue(true),
    ]);
    await pumpUntil(t, () => find.text('In libreria').evaluate().length == 3);
    expect(find.textContaining('3 sono già nella tua libreria', findRichText: true), findsOneWidget);
    expect(yt.asked, isEmpty);
    await t.tap(pill('Importa'));
    await pumpUntil(t, () => find.textContaining('Playlist importata').evaluate().isNotEmpty);
    final pls = (await t.runAsync(() => h.db.select(h.db.playlists).get()))!;
    expect(pls, hasLength(1));
    expect((await tracks(t)).where((x) => x.saved), hasLength(3));
    await h.dispose(t);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('ok at ${scale * 100}% text: no overflow, targets >= 48 dp', (t) async {
      await open(t, scale: scale);
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      expect(t.takeException(), isNull);
      expectTargets48(t);
      await h.dispose(t);
    });
  }

  testWidgets('200% text on 360 px: the title keeps a full-width line, no mid-word break', (t) async {
    await open(t, scale: 2, width: 360);
    await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
    final title = t.getSize(find.text('Serate d’autunno'));
    // «Serate d’autunno» at 46 px is ~330 px wide: it wraps only between words (each line is a whole word).
    expect(title.width, greaterThan(250));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('offline: list reads, Importa is off with the reason and imports nothing', (t) async {
    await open(t, online: false);
    await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(t.widget<SharedPill>(pill('Importa')).onPressed, isNull);
    expect(t.widget<SharedPill>(pill('Importa')).whyOff, isNotNull);
    await t.tap(pill('Importa'), warnIfMissed: false);
    await t.pump();
    expect(yt.asked, isEmpty);
    expect(await tracks(t), isEmpty);
    await h.dispose(t);
  });

  testWidgets('lite build: the list and «Copia link», no Importa', (t) async {
    await open(t, youtube: false);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(pill('Importa'), findsNothing);
    expect(pill('Copia link'), findsOneWidget);
    expect(yt.asked, isEmpty);
    await h.dispose(t);
  });

  for (final music in [true, false]) {
    testWidgets('a row not found offers «Cerca a mano» only with Music ($music)', (t) async {
      await open(t, music: music, gone: {'lmnopqrstuv'});
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      expect(find.byKey(const ValueKey('shared-row-find')), music ? findsOneWidget : findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('«In libreria» tag on a long artist, German, 200% text: no overflow', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(
        body: SharedPlaylistRow(
          row: const SharedRow.search('Una artista con un nome davvero molto molto lungo e mai finito', 'Sera sul molo', seconds: 221),
          match: TrackReadyLibrary(_LibTrack()),
          waiting: false,
          libraryTag: true,
          onShown: () {},
          onTap: () {},
          onFind: () {},
        ),
      ),
      locale: const Locale('de'),
      textScale: 2,
    );
    expect(find.textContaining('Mediathek'), findsWidgets);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('«In libreria» pill at 200% text on 360 px: whole text, under the artist', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(
        body: SharedPlaylistRow(
          row: const SharedRow.search('Una artista con un nome davvero molto molto lungo e mai finito', 'Sera sul molo', seconds: 221),
          match: TrackReadyLibrary(_LibTrack()),
          waiting: false,
          libraryTag: true,
          onShown: () {},
          onTap: () {},
          onFind: () {},
        ),
      ),
      textScale: 2,
    );
    final pillText = find.text('In libreria');
    expect(pillText, findsOneWidget);
    expect(t.renderObject<RenderParagraph>(pillText).didExceedMaxLines, isFalse);
    expect(t.getTopLeft(pillText).dy, greaterThan(t.getBottomLeft(find.textContaining('Una artista')).dy - 1));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('the «già nella tua libreria» note follows the pills while rows settle one by one', (t) async {
    t.view.physicalSize = const Size(1200, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    final ids = [for (var i = 0; i < 12; i++) 'abcdefghi${String.fromCharCode(97 + i)}${String.fromCharCode(97 + i)}'];
    final rows = [for (var i = 0; i < 12; i++) SharedM3u8Row(title: 'Brano $i', artist: 'A', seconds: 200, videoId: ids[i])];
    final repo = StreamRowRepository(h.db);
    await t.runAsync(() async {
      for (final id in ids.take(11)) {
        await repo.ensureStreamRow(ytmSong(id, 'Found $id', artist: 'A', seconds: 200));
        await repo.setSaved('youtube:$id', true);
      }
    });
    await h.pump(t, SharedFileScreen(SharedM3u8('Lista', rows), fileName: 'l.m3u8'), extraOverrides: [
      youtubeServiceProvider.overrideWithValue(yt),
      playerControllerProvider.overrideWithValue(SharedCtrl()),
      networkProbeProvider.overrideWithValue(FakeNet(true)),
      linkOpenerProvider.overrideWithValue(FakeOpener()),
      sharedYoutubeProvider.overrideWithValue(true),
    ]);
    int noteCount() {
      final m = RegExp(r'(\d+) sono già nella tua libreria').firstMatch(
        find.textContaining('nella tua libreria', findRichText: true).evaluate().map((e) => (e.widget as RichText).text.toPlainText()).join(' '),
      );
      return m == null ? -1 : int.parse(m.group(1)!);
    }

    for (var i = 0; i < 60; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump();
      final pills = find.text('In libreria').evaluate().length;
      final n = noteCount();
      if (n != -1) expect(n, pills, reason: 'note and pills agree at every frame');
    }
    expect(find.text('In libreria'), findsNWidgets(11));
    expect(noteCount(), 11);
    await h.dispose(t);
  });

  testWidgets('page closed during the import: the playlist is saved and the message still comes', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    final gate = _GatedRows(h.db);
    await h.pump(
      t,
      const SharedFileScreen(_file, fileName: 'serate.m3u8'),
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(SharedCtrl()),
        networkProbeProvider.overrideWithValue(FakeNet(true)),
        linkOpenerProvider.overrideWithValue(FakeOpener()),
        sharedYoutubeProvider.overrideWithValue(true),
        streamRowRepositoryProvider.overrideWithValue(gate),
      ],
    );
    await t.tap(pill('Importa'));
    await t.pump();
    // The lookup is done; the save is held inside its transaction: the page is closed now.
    await pumpUntil(t, () => gate.entered.isCompleted);
    t.state<NavigatorState>(find.byType(Navigator)).pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SharedPlaylistView), findsNothing);
    gate.open.complete();
    // The «searching» snackbar is still up: the result waits its turn, so time passes in fake seconds.
    for (var i = 0; i < 40 && find.textContaining('Playlist importata').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('Playlist importata: 3 brani'), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('saved rows are counted by the note at once, even when only 3 rows are on screen (no request for them)', (t) async {
    t.view.physicalSize = const Size(400, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    final ids = [for (var i = 0; i < 12; i++) 'abcdefghi${String.fromCharCode(97 + i)}${String.fromCharCode(97 + i)}'];
    final rows = [for (var i = 0; i < 12; i++) SharedM3u8Row(title: 'Brano $i', artist: 'A', seconds: 200, videoId: ids[i])];
    final repo = StreamRowRepository(h.db);
    await t.runAsync(() async {
      for (final id in ids.take(11)) {
        await repo.ensureStreamRow(ytmSong(id, 'Found $id', artist: 'A', seconds: 200));
        await repo.setSaved('youtube:$id', true);
      }
    });
    await h.pump(t, SharedFileScreen(SharedM3u8('Lista', rows), fileName: 'l.m3u8'), extraOverrides: [
      youtubeServiceProvider.overrideWithValue(yt),
      playerControllerProvider.overrideWithValue(SharedCtrl()),
      networkProbeProvider.overrideWithValue(FakeNet(true)),
      linkOpenerProvider.overrideWithValue(FakeOpener()),
      sharedYoutubeProvider.overrideWithValue(true),
    ]);
    await pumpUntil(t, () => find.textContaining('11 sono già nella tua libreria', findRichText: true).evaluate().isNotEmpty);
    expect(find.text('Brano 11'), findsNothing); // the last row is off screen
    expect(find.textContaining('11 sono già nella tua libreria', findRichText: true), findsOneWidget);
    expect(yt.asked.where((q) => ids.take(11).any(q.endsWith)), isEmpty);
    await h.dispose(t);
  });

  testWidgets('a file with more rows than the cap: the message counts the rows of the file', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    yt.hold();
    await h.pump(
      t,
      SharedFileScreen(SharedM3u8(_file.name, _file.rows, totalRows: 7), fileName: 'serate.m3u8'),
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(SharedCtrl()),
        networkProbeProvider.overrideWithValue(FakeNet(true)),
        linkOpenerProvider.overrideWithValue(FakeOpener()),
        sharedYoutubeProvider.overrideWithValue(true),
      ],
    );
    await t.tap(pill('Importa'));
    await t.pump();
    yt.release();
    await pumpUntil(t, () => find.textContaining('Playlist importata').evaluate().isNotEmpty);
    expect(find.text('Playlist importata: 3 brani su 7'), findsOneWidget);
    await h.dispose(t);
  });
}
