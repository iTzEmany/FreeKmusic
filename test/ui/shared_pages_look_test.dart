import 'package:codecore/core/share/share_fragment.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/ui/screens/online/shared_page_parts.dart';
import 'package:codecore/ui/screens/online/shared_track_screen.dart';
import 'package:codecore/ui/theme/cover_tint.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/shared_page_fakes.dart';
import '../support/wait_until.dart';

const _track = SharedFragment(SharedKind.track, 'Hoshi', [
  SharedRow.id('abcdefghijk', artist: 'Mizuki', title: 'Hoshi', seconds: 227),
]);
const _list = SharedFragment(SharedKind.playlist, 'Serate', [
  SharedRow.id('abcdefghijk', artist: 'Marea Alta', title: 'Sera sul molo', seconds: 221),
  SharedRow.id('lmnopqrstuv', artist: 'Kenji', title: 'Neon e pioggia', seconds: 242),
]);
const _cover = Color(0xFFCC2233);

void main() {
  late Harness h;
  late SharedYt yt;

  Future<void> open(
    WidgetTester t,
    Widget page, {
    Size size = const Size(400, 900),
    CcColors colors = CcColors.notte,
    bool hold = false,
    double textScale = 1,
    Color? tint,
    Future<void> Function(Harness)? seed,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    if (seed != null) await t.runAsync(() => seed(h));
    yt = SharedYt();
    if (hold) yt.hold();
    await h.pump(
      t,
      page,
      colors: colors,
      textScale: textScale,
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(SharedCtrl()),
        networkProbeProvider.overrideWithValue(FakeNet(true)),
        sharedYoutubeProvider.overrideWithValue(true),
        // The picture is not fetched in a test: its tint is given.
        urlTintProvider.overrideWith((ref, url) async => tint),
      ],
    );
  }

  Finder pill(String label) => find.widgetWithText(SharedPill, label);
  Color scaffoldColor(WidgetTester t) => Theme.of(t.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
  double contrast(Color a, Color b) {
    final l1 = a.computeLuminance(), l2 = b.computeLuminance();
    return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) / (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
  }

  for (final colors in [CcColors.notte, CcColors.chiaro]) {
    testWidgets('D1: the page takes its colour from the cover (${colors.isLight ? 'light' : 'dark'}) and keeps the text readable', (t) async {
      await open(t, const SharedTrackScreen(_track), colors: colors, tint: _cover);
      await t.pump();
      final page = scaffoldColor(t);
      expect(page, heroTint(_cover, colors.heroBase, light: colors.isLight));
      expect(page, isNot(colors.bg));
      expect(contrast(colors.text, page), greaterThanOrEqualTo(7));
      // The tiles and notes follow the page (mockup l1, l2).
      final cc = Theme.of(t.element(find.byType(Scaffold).first)).extension<CcColors>()!;
      expect(cc.bg, page);
      expect(cc.surface2, pageLayer(cc, 1));
      await h.dispose(t);
    });
  }

  for (final colors in [CcColors.notte, CcColors.chiaro]) {
    testWidgets('D1: no cover tint: the mockup tint, not the plain background (${colors.isLight ? 'light' : 'dark'})', (t) async {
      await open(t, const SharedTrackScreen(_track), colors: colors, hold: true);
      await t.pump();
      final page = scaffoldColor(t);
      expect(page, fallbackPageTint(colors));
      expect(page, colors.isLight ? const Color(0xFFE2EBF6) : const Color(0xFF111B2B));
      expect(page, isNot(colors.bg));
      expect(contrast(colors.text, page), greaterThanOrEqualTo(7));
      yt.release();
      await h.dispose(t);
    });
  }

  testWidgets('shuffle is enabled while the rows load, ring as the other pills', (t) async {
    await open(t, OnlinePlaylistScreen(OnlineCollectionRef.shared(_list)), hold: true);
    await t.pump();
    final ring = t.widget<OutlinedButton>(find.descendant(of: find.byType(ShufflePill), matching: find.byType(OutlinedButton)));
    expect(ring.onPressed, isNotNull);
    final cc = Theme.of(t.element(find.byType(Scaffold).first)).extension<CcColors>()!;
    expect(ring.style!.side!.resolve({})!.color, pageLayer(cc, 2));
    yt.release();
    await h.dispose(t);
  });

  testWidgets('O2: the chips grow with the text size, no overflow', (t) async {
    Finder chip() => find.ancestor(of: find.text('YouTube Music'), matching: find.byType(ConstrainedBox)).first;
    await open(t, const SharedTrackScreen(_track));
    await pumpUntil(t, () => pill('Riproduci').evaluate().isNotEmpty);
    final base = t.getSize(chip()).height;
    await h.dispose(t);
    await open(t, const SharedTrackScreen(_track), textScale: 2);
    await pumpUntil(t, () => pill('Riproduci').evaluate().isNotEmpty);
    expect(t.getSize(chip()).height, greaterThan(base));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('O3: until the lookup decides, no Riproduci/Salva and no actions; a gone track never shows them', (t) async {
    await open(t, const SharedTrackScreen(_track), hold: true);
    await t.pump();
    expect(pill('Riproduci'), findsNothing);
    expect(pill('Salva'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    yt.release();
    await pumpUntil(t, () => pill('Riproduci').evaluate().isNotEmpty);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(t);
  });

  testWidgets('O3: a gone track goes from the spinner to «gone», never through the found page', (t) async {
    await open(t, const SharedTrackScreen(_track), hold: true);
    yt.gone.add('abcdefghijk');
    await t.pump();
    expect(pill('Riproduci'), findsNothing);
    yt.release();
    await pumpUntil(t, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);
    expect(pill('Riproduci'), findsNothing);
    expect(pill('Cerca nel catalogo'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('D2: «Salva» is the «+» of the app', (t) async {
    await open(t, OnlinePlaylistScreen(OnlineCollectionRef.shared(_list)));
    final icon = find.descendant(of: pill('Salva'), matching: find.byType(Icon));
    expect(t.widget<Icon>(icon).icon, Icons.add_circle_outline_rounded);
    await h.dispose(t);
  });

  testWidgets('D3: rows not yet linked and not found are the grey of the page, not the purple surface', (t) async {
    await open(t, OnlinePlaylistScreen(OnlineCollectionRef.shared(_list)), hold: true, size: const Size(400, 1600));
    final cc = Theme.of(t.element(find.byType(Scaffold).first)).extension<CcColors>()!;
    final tiles = find.byWidgetPredicate((w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == cc.surface2);
    expect(tiles, findsWidgets);
    expect(cc.surface2, isNot(CcColors.notte.surface2));
    expect(cc.surface2, pageLayer(cc, 1));
    await h.dispose(t);
  });

  testWidgets('D4: on a wide window the content stops at 960 dp and Riproduci keeps its own width', (t) async {
    await open(t, OnlinePlaylistScreen(OnlineCollectionRef.shared(_list)), size: const Size(1600, 900));
    expect(t.getSize(pill('Riproduci')).width, lessThan(300));
    final list = find.byType(CustomScrollView).first;
    expect(t.getSize(list).width, lessThanOrEqualTo(960));
    // Beside the cover: the buttons are above the bottom of the 200 dp mosaic, in the header.
    expect(t.getTopLeft(pill('Riproduci')).dy, lessThan(t.getTopLeft(find.text('Brani')).dy));
    await h.dispose(t);
  });

  testWidgets('D4: on a phone the buttons still fill the row', (t) async {
    await open(t, OnlinePlaylistScreen(OnlineCollectionRef.shared(_list)));
    expect(t.getSize(pill('Riproduci')).width, greaterThan(120));
    expect(t.getSize(find.byType(CustomScrollView).first).width, 400);
    await h.dispose(t);
  });

  testWidgets('D5: «Salvato» shows at once on tap', (t) async {
    await open(t, const SharedTrackScreen(_track));
    await pumpUntil(t, () => pill('Salva').evaluate().isNotEmpty);
    await t.tap(pill('Salva'));
    // Two frames: the saved key, then the state the mark derives from it.
    await t.pump();
    await t.pump();
    expect(pill('Salvato'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('D5: a track already in the library opens as «Salvato», with no lookup answer needed', (t) async {
    await open(
      t,
      const SharedTrackScreen(_track),
      hold: true,
      seed: (h) async {
        final id = await StreamRowRepository(h.db).ensureStreamRow(ytmSong('abcdefghijk', 'Hoshi'));
        await (h.db.update(h.db.tracks)..where((r) => r.id.equals(id))).write(const TracksCompanion(saved: Value(true)));
      },
    );
    await pumpUntil(t, () => pill('Salvato').evaluate().isNotEmpty);
    expect(find.text('In libreria'), findsOneWidget);
    yt.release();
    await h.dispose(t);
  });

  testWidgets('track cover: the picture of the video id is asked at once, before the lookup answers', (t) async {
    await open(t, const SharedTrackScreen(_track), hold: true);
    ImageProvider raw(ImageProvider p) => p is ResizeImage ? p.imageProvider : p;
    final urls = [for (final i in t.widgetList<Image>(find.byType(Image))) if (raw(i.image) is NetworkImage) (raw(i.image) as NetworkImage).url];
    expect(urls, contains('https://i.ytimg.com/vi/abcdefghijk/mqdefault.jpg'));
    yt.release();
    await h.dispose(t);
  });
}
