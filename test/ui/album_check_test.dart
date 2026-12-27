// The check of a real online album page removes what its «+» saved, though those songs then count as owned.
import 'package:codecore/data/settings/settings_store.dart' show StorageMode;
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/services/shuffle_plus/plus_allowed.dart' show ShufflePlusBlock;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/wait_until.dart';
import 'package:codecore/ui/widgets/library_mark.dart';
import '../support/mark_finder.dart';
final _album = YtmAlbum(
  browseId: 'MPREb_wall',
  title: 'The Wall',
  artist: const YtmArtistRef(id: 'UCpf', name: 'Pink Floyd'),
  tracks: [
    YtmAlbumTrack(1, ytmSong('a', 'In the Flesh?', seconds: 199)),
    YtmAlbumTrack(2, ytmSong('b', 'The Thin Ice', seconds: 147)),
  ],
);

class _Ctrl implements PlayerController {
  final calls = <String>[];
  @override
  bool inJam = false;

  @override
  Future<void> playMixed(List<MixItem> items,
          {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async =>
      calls.add('mixed ${items.map((i) => i.online!.id).join(',')} at=$index ${context?.kind.name}/${context?.name} key=$listKey');

  @override
  Future<ShufflePlusBlock?> cycleListShuffle(Object key, {List<int>? ids, bool plus = true}) async {
    calls.add('toggle $key plus=$plus');
    return null;
  }
  @override
  bool isPlayingList(Object key) => false;
  @override
  Future<void> enqueueOnline(YtResult r) async => calls.add('enqueue ${r.id}');

  @override
  bool get jamQueueFull => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Downloads extends DownloadsNotifier {
  final adds = <String>[];
  @override
  List<DownloadItem> build() => [];
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    adds.add('${r.id} ${tag ?? 'plain'}');
    return false;
  }
}

void main() {
  late _Ctrl ctrl;
  late _Downloads downloads;

  Future<Harness> show(WidgetTester tester, {bool jam = false, StorageMode? mode}) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ctrl = _Ctrl()..inJam = jam;
    downloads = _Downloads();
    final h = await Harness.create(tester);
    if (mode != null) await tester.runAsync(() => h.store.writeSettings(h.store.readSettings().copyWith(storageMode: mode)));
    await tester.runAsync(() => h.db.customStatement(
        "INSERT INTO playlists (name, created_at, uuid, updated_at) VALUES ('P1', 1, 'u1', 1)"));
    await h.pump(tester, const OnlineAlbumScreen(browseId: 'MPREb_wall'), extraOverrides: [
      onlineAlbumProvider.overrideWith((ref, id) async => CatalogResult(_album, DateTime(2026, 10, 22))),
      playerControllerProvider.overrideWithValue(ctrl),
      downloadsProvider.overrideWith(() => downloads),
    ]);
    await pumpUntil(tester, () => find.text('The Thin Ice').evaluate().isNotEmpty, reason: 'the album tracks show');
    await tester.pumpAndSettle();
    return h;
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<List<bool>> saved(WidgetTester t, Harness h) async =>
      (await t.runAsync(() async => [for (final r in await h.db.select(h.db.tracks).get()) r.saved]))!;

  // Header mark = last LibraryMark whose look is header; rows are the other ones.
  Finder marks(MarkLook look) => find.byWidgetPredicate((w) => w is LibraryMark && w.look == look);

  testWidgets('album page: the header check takes back what the header «+» saved', (tester) async {
    final h = await show(tester, mode: StorageMode.stream);
    await tester.tap(find.descendant(of: marks(MarkLook.header), matching: markIcon(Icons.add_circle_outline_rounded)));
    await settle(tester);
    expect(await saved(tester, h), [true, true]);
    expect(find.descendant(of: marks(MarkLook.header), matching: markIcon(Icons.check_circle_outline_rounded)), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(OnlineAlbumScreen))).clearSnackBars();
    await settle(tester);

    await tester.tap(find.descendant(of: marks(MarkLook.header), matching: markIcon(Icons.check_circle_outline_rounded)));
    await settle(tester);
    // A later fix asks before removing several songs: confirm if it does.
    if (find.text('Rimuovi').evaluate().isNotEmpty) {
      await tester.tap(find.text('Rimuovi').last);
      await settle(tester);
    }
    expect(await saved(tester, h), [false, false], reason: 'the check removes the saved songs');
    await h.dispose(tester);
  });

  testWidgets('album page: a row check removes its saved song', (tester) async {
    final h = await show(tester, mode: StorageMode.stream);
    await tester.tap(marks(MarkLook.cover).first);
    await settle(tester);
    expect(await saved(tester, h), [true]);
    ScaffoldMessenger.of(tester.element(find.byType(OnlineAlbumScreen))).clearSnackBars();
    await settle(tester);

    await tester.tap(marks(MarkLook.cover).first);
    await settle(tester);
    expect(await saved(tester, h), [false], reason: 'the check removes the saved song');
    await h.dispose(tester);
  });
}
