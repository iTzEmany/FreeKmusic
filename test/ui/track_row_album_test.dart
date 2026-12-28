import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/selection_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:codecore/ui/widgets/cover_badge.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/ui/widgets/library_mark.dart';
import 'package:codecore/ui/widgets/net_thumbnail.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:codecore/ui/widgets/track_row_selection.dart';
import 'package:codecore/ui/widgets/track_table.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/mark_finder.dart';

const _wide = Size(1280, 800), _phone = Size(400, 800);

YtResult _song({String id = 'v1', String artist = 'Ann', String? thumbnail, String? album = 'The record'}) => YtResult(
  id: id,
  title: 'Online song',
  channel: 'Chan',
  duration: const Duration(seconds: 90),
  artists: [artist],
  album: album,
  thumbnailUrl: thumbnail,
);

class _Downloads extends DownloadsNotifier {
  final adds = <String>[];
  @override
  List<DownloadItem> build() => [];
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    adds.add(r.id);
    return false;
  }
}

class _Ctrl implements PlayerController {
  @override
  bool get inJam => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late Harness h;
  late List<Track> tracks;

  Future<void> setUpRows(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 2);
    await tester.runAsync(() async {
      await (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 0')))
          .write(const TracksCompanion(artist: Value('Ann'), album: Value('The record'), trackNumber: Value(7)));
      await (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 1')))
          .write(const TracksCompanion(artist: Value('Guest'), album: Value('The record'), trackNumber: Value(123)));
      tracks = await (h.db.select(h.db.tracks)..orderBy([(t) => OrderingTerm(expression: t.id)])).get();
    });
  }

  Future<void> pump(WidgetTester tester, Widget body, {double scale = 1, TextDirection? direction, _Downloads? downloads}) async {
    await h.pump(
      tester,
      Scaffold(body: direction == null ? body : Directionality(textDirection: direction, child: body)),
      textScale: scale,
      extraOverrides: [
        playerControllerProvider.overrideWithValue(_Ctrl()),
        if (downloads != null) downloadsProvider.overrideWith(() => downloads),
      ],
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Widget table({bool inAlbum = true, RowSelection? selection}) => CustomScrollView(
    slivers: [
      TrackTable(tracks: tracks, compact: false, onPlay: (_, _) {}, inAlbum: inAlbum, albumArtist: 'Ann', selection: selection),
    ],
  );

  final painted = find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is CoverBadgePainter);

  for (final rtl in [false, true]) {
    for (final album in [false, true]) {
      testWidgets('the badge sits on the bottom end corner of the ${album ? 40 : 48} dp cover${rtl ? ', RTL' : ''}', (tester) async {
        await setUpRows(tester, _phone);
        await pump(
          tester,
          TrackRow(track: tracks.first, variant: album ? TrackRowVariant.album : TrackRowVariant.standard, onTap: () {}),
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
        );
        final cover = tester.getRect(find.byType(CoverImage));
        expect(cover.width, album ? 40 : 48);
        expect(tester.getSize(find.byType(LibraryMark)), const Size(48, 48));
        final origin = tester.getTopLeft(painted);
        final corner = (rtl ? cover.bottomLeft : cover.bottomRight) - origin;
        // Muted check: a 20 dp circle reaching 4 dp past the corner.
        expect(painted, paints..circle(x: corner.dx + (rtl ? 6 : -6), y: corner.dy - 6, radius: 10));
        await h.dispose(tester);
      });
    }
  }

  testWidgets('an album row on a phone has the number, then the cover; the row plays when tapped', (tester) async {
    await setUpRows(tester, _phone);
    var played = 0;
    await pump(tester, TrackRow(track: tracks.first, variant: TrackRowVariant.album, onTap: () => played++));
    expect(tester.getTopRight(find.text('7')).dx, lessThan(tester.getTopLeft(find.byType(CoverImage)).dx));
    expect(tester.getTopRight(find.byType(CoverImage)).dx, lessThan(tester.getTopLeft(find.text('Song 0')).dx));
    await tester.tap(find.text('Song 0'));
    expect(played, 1);
    await h.dispose(tester);
  });

  testWidgets('an online album row: the whole 48 dp box of the cover is the mark, the rest is the row', (tester) async {
    await setUpRows(tester, _phone);
    final downloads = _Downloads();
    var played = 0;
    await pump(
      tester,
      OnlineSongTile(result: _song(), index: 0, selectionKey: 'k', number: 3, onTap: () => played++),
      downloads: downloads,
    );
    expect(tester.getSize(find.byType(NetThumbnail)), const Size(40, 40));
    expect(tester.getSize(find.byType(LibraryMark)), const Size(48, 48));
    await tester.tapAt(tester.getTopLeft(find.byType(LibraryMark)) + const Offset(2, 2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(downloads.adds, ['v1']);
    expect(played, 0);
    await tester.tap(find.text('Online song'));
    expect(played, 1);
    await h.dispose(tester);
  });

  for (final size in [_phone, _wide]) {
    testWidgets('album rows hide the album artist and show another one (${size.width})', (tester) async {
      await setUpRows(tester, size);
      await pump(tester, table());
      expect(find.text('Ann'), findsNothing);
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('The record'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('online album rows hide the album artist, whatever its case (${size.width})', (tester) async {
      await setUpRows(tester, size);
      await pump(
        tester,
        ListView(
          children: [
            OnlineSongTile(result: _song(), index: 0, selectionKey: 'k', number: 1, albumArtist: ' ann '),
            OnlineSongTile(result: _song(id: 'v2', artist: 'Guest'), index: 1, selectionKey: 'k', number: 2, albumArtist: 'Ann'),
          ],
        ),
      );
      expect(find.textContaining('Ann'), findsNothing);
      expect(find.textContaining('Guest'), findsOneWidget);
      expect(find.text('The record'), findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('the wide album table has number, title and duration only, and its rows sit under them', (tester) async {
    await setUpRows(tester, _wide);
    await pump(tester, table());
    expect(find.text('Titolo'), findsOneWidget);
    expect(find.text('Artista'), findsNothing);
    expect(find.text('Album'), findsNothing);
    expect(tester.getTopLeft(find.text('Song 0')).dx, tester.getTopLeft(find.text('Titolo')).dx);
    expect(tester.getCenter(find.text('7')).dx, tester.getCenter(find.text('#')).dx);
    await h.dispose(tester);
  });

  testWidgets('a standard wide table keeps the artist and album columns', (tester) async {
    await setUpRows(tester, _wide);
    await pump(tester, table(inAlbum: false));
    expect(find.text('Artista'), findsOneWidget);
    expect(find.text('Album'), findsOneWidget);
    expect(find.text('Ann'), findsOneWidget);
    expect(find.text('The record'), findsNWidgets(2));
    await h.dispose(tester);
  });

  testWidgets('online album rows line up with the pinned header, which stays while they scroll', (tester) async {
    await setUpRows(tester, _wide);
    await pump(
      tester,
      CustomScrollView(
        slivers: [
          const TrackTableHeaderSliver(compact: false, inAlbum: true),
          SliverList.list(
            children: [
              for (var i = 0; i < 20; i++)
                OnlineSongTile(result: _song(id: 'v$i', artist: 'Ann'), index: i, selectionKey: 'k', number: i + 1, albumArtist: 'Ann'),
            ],
          ),
        ],
      ),
    );
    expect(tester.getTopLeft(find.text('Online song').first).dx, tester.getTopLeft(find.text('Titolo')).dx);
    expect(tester.getCenter(find.text('1')).dx, tester.getCenter(find.text('#')).dx);
    expect(tester.getCenter(find.text('1:30').first).dx, tester.getCenter(find.text('Durata')).dx);
    final top = tester.getTopLeft(find.text('Titolo'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Titolo')), top);
    await h.dispose(tester);
  });

  testWidgets('an online song without a picture takes the album cover', (tester) async {
    await setUpRows(tester, _phone);
    await pump(
      tester,
      ListView(
        children: [
          OnlineSongTile(result: _song(), index: 0, selectionKey: 'k', coverUrl: 'https://x/album.jpg'),
          OnlineSongTile(result: _song(id: 'v2', thumbnail: 'https://x/own.jpg'), index: 1, selectionKey: 'k', coverUrl: 'https://x/album.jpg'),
        ],
      ),
    );
    expect(
      tester.widgetList<NetThumbnail>(find.byType(NetThumbnail)).map((t) => t.url),
      ['https://x/album.jpg', 'https://x/own.jpg'],
    );
    await h.dispose(tester);
  });

  testWidgets('albumAsSubtitle shows the album instead of the artist, nothing when unknown', (tester) async {
    await setUpRows(tester, _phone);
    await pump(
      tester,
      ListView(
        children: [
          OnlineSongTile(result: _song(), index: 0, selectionKey: 'k', albumAsSubtitle: true),
          OnlineSongTile(result: _song(id: 'v2', album: null), index: 1, selectionKey: 'k', albumAsSubtitle: true),
        ],
      ),
    );
    expect(find.text('The record, 1:30'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);
    expect(find.textContaining('Ann'), findsNothing);
    expect(find.textContaining('Chan'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('picking an album row keeps the number and puts the box on the cover', (tester) async {
    await setUpRows(tester, _wide);
    await pump(tester, table(selection: RowSelection(listKey: SelectionKey.all.key, visibleIds: [for (final t in tracks) t.id])));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Song 0'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SelectionBox), findsNWidgets(2));
    expect(tester.widget<SelectionBox>(find.byType(SelectionBox).first).selected, isTrue);
    expect(tester.getCenter(find.byType(SelectionBox).first), tester.getCenter(find.byType(CoverImage).first));
    expect(find.text('7'), findsOneWidget);
    expect(markIcon(Icons.check_circle_rounded), findsNothing);
    await h.dispose(tester);
  });

  for (final size in [const Size(360, 800), _wide]) {
    testWidgets('a three digit number is not cut at 200% text (${size.width})', (tester) async {
      await setUpRows(tester, size);
      await pump(tester, TrackRow(track: tracks.last, variant: TrackRowVariant.album, onTap: () {}), scale: 2);
      final number = tester.widget<Text>(find.text('123'));
      final digits = TextPainter(
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(2),
        text: TextSpan(text: '123', style: number.style),
      )..layout();
      // The test font is 1 em wide per glyph; real digits are 0.6 em at most.
      expect(tester.getSize(find.text('123')).width, greaterThanOrEqualTo(digits.width * 0.6));
      digits.dispose();
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }
}
