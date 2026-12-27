import 'package:codecore/core/online/yt_types.dart' show YtErrorKind, YtException;
import 'package:codecore/core/share/share_fragment.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/providers/issue_providers.dart' show linkOpenerProvider;
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/ui/screens/online/shared_page_parts.dart';
import 'package:codecore/ui/screens/online/shared_track_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/shared_page_fakes.dart';
import '../support/wait_until.dart';

const _fragment = SharedFragment(SharedKind.track, 'Hoshi no kaerimichi', [
  SharedRow.id('abcdefghijk', artist: 'Mizuki Aoyama', title: 'Hoshi no kaerimichi', seconds: 227),
]);

void main() {
  late Harness h;
  late SharedYt yt;
  late SharedCtrl ctrl;
  late FakeOpener opener;

  Future<void> open(
    WidgetTester t, {
    SharedFragment f = _fragment,
    double scale = 1,
    bool youtube = true,
    bool online = true,
    bool gone = false,
    bool hold = false,
    CcColors colors = CcColors.notte,
  }) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    if (gone) yt.gone.add(f.rows.first.id!);
    if (hold) yt.hold();
    ctrl = SharedCtrl();
    opener = FakeOpener();
    await h.pump(
      t,
      SharedTrackScreen(f),
      textScale: scale,
      colors: colors,
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(ctrl),
        networkProbeProvider.overrideWithValue(FakeNet(online)),
        linkOpenerProvider.overrideWithValue(opener),
        sharedYoutubeProvider.overrideWithValue(youtube),
      ],
    );
  }

  Finder pill(String label) => find.widgetWithText(SharedPill, label);
  bool enabled(WidgetTester t, String label) => t.widget<SharedPill>(pill(label)).onPressed != null;

  Future<void> noOverflow(WidgetTester t) async {
    expect(t.takeException(), isNull);
    expectTargets48(t);
  }

  for (final scale in [1.0, 2.0]) {
    final pc = '${scale * 100}%';

    testWidgets('ready at $pc text: from the link, nothing plays by itself, no album or year', (t) async {
      await open(t, scale: scale);
      await pumpUntil(t, () => yt.asked.isNotEmpty);
      await t.pump();
      expect(find.text('Hoshi no kaerimichi'), findsWidgets);
      expect(find.text('Mizuki Aoyama'), findsOneWidget);
      expect(find.text('3:47'), findsOneWidget);
      expect(find.text('YouTube Music'), findsOneWidget);
      expect(find.text('Altri brani di Mizuki Aoyama'), findsOneWidget);
      expect(ctrl.played, isEmpty);
      expect(t.getSemantics(pill('Riproduci')), isSemantics(label: 'Riproduci', isButton: true, hasEnabledState: true, isEnabled: true));
      await noOverflow(t);
      await h.dispose(t);
    });

    testWidgets('gone at $pc text: stays with title and artist, «Cerca nel catalogo»', (t) async {
      await open(t, scale: scale, gone: true);
      await pumpUntil(t, () => find.text('Cerca nel catalogo').evaluate().isNotEmpty);
      expect(find.text('Mizuki Aoyama'), findsOneWidget);
      expect(find.textContaining('non è più disponibile', findRichText: true), findsOneWidget);
      expect(pill('Riproduci'), findsNothing);
      await noOverflow(t);
      await h.dispose(t);
    });

    testWidgets('offline at $pc text: title and artist stay, Riproduci and Salva off with the reason', (t) async {
      await open(t, scale: scale, online: false);
      await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
      expect(find.text('Mizuki Aoyama'), findsOneWidget);
      expect(enabled(t, 'Riproduci'), isFalse);
      expect(enabled(t, 'Salva'), isFalse);
      expect(find.text('Riprova'), findsOneWidget);
      expect(yt.asked, isEmpty);
      await noOverflow(t);
      await h.dispose(t);
    });

    testWidgets('lite at $pc text: «Copia link» and «Versione completa», no lookup', (t) async {
      await open(t, scale: scale, youtube: false);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Copia link'), findsWidgets);
      expect(find.text('Versione completa'), findsOneWidget);
      expect(pill('Riproduci'), findsNothing);
      expect(yt.asked, isEmpty);
      await noOverflow(t);
      await h.dispose(t);
    });
  }

  testWidgets('light theme at 200% text', (t) async {
    await open(t, scale: 2, colors: CcColors.chiaro);
    await pumpUntil(t, () => yt.asked.isNotEmpty);
    await noOverflow(t);
    await h.dispose(t);
  });

  testWidgets('Riproduci plays in one tap, twice quickly plays once', (t) async {
    await open(t, hold: true);
    expect(pill('Riproduci'), findsNothing, reason: 'the buttons wait for the lookup');
    yt.release();
    await pumpUntil(t, () => pill('Riproduci').evaluate().isNotEmpty);
    await t.tap(pill('Riproduci'));
    await t.pump();
    await t.tap(pill('Riproduci'), warnIfMissed: false);
    await t.pump();
    await pumpUntil(t, () => ctrl.played.isNotEmpty);
    await t.pump(const Duration(milliseconds: 100));
    expect(ctrl.played, ['abcdefghijk']);
    await h.dispose(t);
  });

  // Changed by 270.12: «Salva» is the «+» of the app (the library, not the favourites); the check takes it out.
  testWidgets('Salva keeps the track in the library once, the page says so; «Salvato» takes it out', (t) async {
    await open(t);
    await pumpUntil(t, () => yt.asked.isNotEmpty);
    expect(await t.runAsync(() => h.db.select(h.db.tracks).get()), isEmpty, reason: 'nothing saved before the tap');
    await t.tap(pill('Salva'));
    await pumpUntil(t, () => pill('Salvato').evaluate().isNotEmpty);
    var rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.single.saved, isTrue);
    expect(rows.single.isFavorite, isFalse);
    expect(find.text('In libreria'), findsOneWidget);
    await noOverflow(t);
    await t.tap(pill('Salvato'));
    await pumpUntil(t, () => pill('Salva').evaluate().isNotEmpty);
    rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    expect(rows.single.saved, isFalse);
    await h.dispose(t);
  });

  testWidgets('«Apri su YouTube Music» opens the address of the validated id only', (t) async {
    await open(t);
    await pumpUntil(t, () => yt.asked.isNotEmpty);
    await t.tap(find.text('Apri su YouTube Music'));
    await t.pump();
    expect(opener.urls, ['https://music.youtube.com/watch?v=abcdefghijk']);
    await h.dispose(t);
  });

  group('words of an old link', () {
    const oldLink = SharedFragment(SharedKind.track, 'Bohemian Rhapsody', [SharedRow.id('abcdefghijk')]);

    testWidgets('offline: the link title is the heading, not the stand-in', (t) async {
      await open(t, f: oldLink, online: false);
      await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
      expect(find.text('Bohemian Rhapsody'), findsOneWidget);
      expect(find.text('Brano di YouTube Music'), findsNothing);
      await h.dispose(t);
    });

    testWidgets('gone: «Cerca nel catalogo» searches the link title', (t) async {
      await open(t, f: oldLink, gone: true);
      await pumpUntil(t, () => find.text('Cerca nel catalogo').evaluate().isNotEmpty);
      expect(find.textContaining('«Bohemian Rhapsody»', findRichText: true), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('gone with no words at all: nothing to search, the stand-in is never a query', (t) async {
      await open(t, f: const SharedFragment(SharedKind.track, untitledShare, [SharedRow.id('abcdefghijk')]), gone: true);
      await pumpUntil(t, () => find.text('Cerca nel catalogo').evaluate().isNotEmpty);
      expect(find.text('Brano di YouTube Music'), findsOneWidget);
      expect(find.textContaining('«Brano di YouTube Music»', findRichText: true), findsNothing);
      expect(t.widget<SharedPill>(pill('Cerca nel catalogo')).onPressed, isNull);
      await h.dispose(t);
    });
  });

  testWidgets('a lookup that failed says so with «Riprova», and Riproduci asks again', (t) async {
    await open(t, hold: true);
    yt.failAll = const YtException(YtErrorKind.toolOutdated);
    yt.release();
    await pumpUntil(t, () => find.textContaining('Alcuni brani non sono stati controllati.', findRichText: true).evaluate().isNotEmpty);
    expect(find.textContaining('non è più disponibile', findRichText: true), findsNothing);
    expect(find.text('Riprova'), findsOneWidget);
    await noOverflow(t);
    yt.failAll = null;
    await t.tap(pill('Riproduci'));
    await pumpUntil(t, () => ctrl.played.isNotEmpty);
    await h.dispose(t);
  });

  testWidgets('a failed Salva puts the pill back to «Salva» and saves nothing', (t) async {
    await open(t, hold: true);
    yt.failAll = const YtException(YtErrorKind.toolOutdated);
    yt.release();
    await pumpUntil(t, () => find.textContaining('Alcuni brani non sono stati controllati.', findRichText: true).evaluate().isNotEmpty);
    await t.tap(pill('Salva'));
    await pumpUntil(t, () => pill('Salva').evaluate().isNotEmpty);
    expect(pill('Salvato'), findsNothing);
    expect(await t.runAsync(() => h.db.select(h.db.tracks).get()), isEmpty);
    await h.dispose(t);
  });
}
