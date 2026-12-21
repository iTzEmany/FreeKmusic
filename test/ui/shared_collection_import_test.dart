import 'dart:async';

import 'package:codecore/core/online/yt_types.dart' show YtErrorKind, YtException;
import 'package:codecore/core/share/share_fragment.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/issue_providers.dart' show linkOpenerProvider;
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show isPlayingProvider;
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/data/library/track_matcher.dart' show MatchThresholds;
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/smart_search_providers.dart' show collectionMatcherProvider;
import 'package:codecore/providers/ui_providers.dart' show searchPrefillProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/services/online/net/request_budget.dart' show WindowLimiter;
import 'package:codecore/services/online/net/source_cooldown.dart';
import 'package:codecore/services/online/search/query_match.dart' show MediaKind;
import 'package:codecore/services/online/search/shared_text.dart';
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/ui/screens/online/shared_page_parts.dart';
import 'package:codecore/ui/screens/online/shared_playlist_rows.dart' show sharedPlayingKeyProvider;
import 'package:codecore/ui/widgets/equalizer_bars.dart';
import 'package:codecore/ui/shell/shared_collection_import.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/shared_page_fakes.dart';
import '../support/wait_until.dart';

const _meta = SharedRow.id('abcdefghijk', artist: 'Marea Alta', title: 'Sera sul molo', seconds: 221);
const _fragment = SharedFragment(SharedKind.playlist, 'Serate', [
  _meta,
  SharedRow.id('lmnopqrstuv', artist: 'Kenji', title: 'Neon e pioggia', seconds: 242),
  SharedRow.id('wxyzabcdefg', artist: 'Ilaria', title: 'Casa di vetro', seconds: 198),
]);

void main() {
  late Harness h;
  late SharedYt yt;
  late SharedCtrl ctrl;
  late FakeNet net;
  late FakeOpener opener;

  Future<void> open(
    WidgetTester t, {
    SharedFragment f = _fragment,
    double scale = 1,
    bool youtube = true,
    bool online = true,
    bool hold = false,
    double height = 900, // a tall view at 200% text, so that the rows are built (a sliver builds what is in view)
    CcColors colors = CcColors.notte,
    Widget? home,
    List<Override> more = const [],
  }) async {
    t.view.physicalSize = Size(400, height);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = SharedYt();
    if (hold) yt.hold();
    ctrl = SharedCtrl();
    net = FakeNet(online);
    opener = FakeOpener();
    await h.pump(
      t,
      home ?? OnlinePlaylistScreen(OnlineCollectionRef.shared(f)),
      textScale: scale,
      colors: colors,
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(ctrl),
        networkProbeProvider.overrideWithValue(net),
        linkOpenerProvider.overrideWithValue(opener),
        sharedYoutubeProvider.overrideWithValue(youtube),
        ...more,
      ],
    );
  }

  Future<List<Playlist>> playlists(WidgetTester t) => t.runAsync(() => h.db.select(h.db.playlists).get()).then((v) => v!);

  Finder pill(String label) => find.widgetWithText(SharedPill, label);
  bool enabled(WidgetTester t, String label) => t.widget<SharedPill>(pill(label)).onPressed != null;

  testWidgets('the list is there at once, from the link, before any lookup answers', (t) async {
    await open(t, hold: true);
    expect(find.text('Serate'), findsWidgets);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(find.text('Marea Alta'), findsOneWidget);
    expect(find.text('3:41'), findsNothing, reason: 'a row being linked shows its spinner, not the length');
    expect(find.textContaining('3 brani, 11 min'), findsOneWidget);
    expect(find.textContaining('Collego i brani a YouTube Music…', findRichText: true), findsWidgets);
    expect(enabled(t, 'Riproduci'), isTrue, reason: 'Play works while rows are being linked');
    expect(ctrl.mixed, isEmpty, reason: 'no autoplay');
    yt.release();
    await h.dispose(t);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('ok state at ${scale * 100}% text: no overflow, targets >= 48 dp, semantics', (t) async {
      await open(t, scale: scale);
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      expect(t.takeException(), isNull);
      expectTargets48(t);
      expect(t.getSemantics(pill('Riproduci')), isSemantics(label: 'Riproduci', isButton: true, hasEnabledState: true, isEnabled: true));
      expect(find.bySemanticsLabel('Sera sul molo, Marea Alta, 3:41'), findsOneWidget);
      await h.dispose(t);
    });
  }

  testWidgets('light theme, 200% text: no overflow', (t) async {
    await open(t, scale: 2, colors: CcColors.chiaro);
    await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('first play is one tap, and a second tap while it runs does nothing', (t) async {
    await open(t, hold: true);
    await t.tap(pill('Riproduci'));
    await t.pump();
    await t.tap(pill('Riproduci'), warnIfMissed: false);
    await t.pump();
    yt.release();
    await pumpUntil(t, () => ctrl.mixed.isNotEmpty);
    await t.pump(const Duration(milliseconds: 100));
    expect(ctrl.mixed.length, 1);
    expect(ctrl.mixed.single.first, 'abcdefghijk');
    await h.dispose(t);
  });

  testWidgets('nothing is saved until «Salva» is tapped; a second tap while saving says it is busy', (t) async {
    await open(t, hold: true); // the lookups are under way: Salva has to wait for them
    expect(await playlists(t), isEmpty);
    await t.tap(pill('Salva'));
    await t.pump();
    await t.tap(pill('Salva'), warnIfMissed: false);
    await t.pump();
    expect(find.text('Importazione già in corso'), findsOneWidget);
    yt.release();
    await pumpUntil(t, () => find.textContaining('Salvata come').evaluate().isNotEmpty);
    expect((await playlists(t)).map((p) => p.name), ['Serate']);
    await h.dispose(t);
  });

  testWidgets('Salva with a row not found saves the others and says «2 su 3»', (t) async {
    await open(t, hold: true);
    yt.gone.add('lmnopqrstuv');
    await t.tap(pill('Salva'));
    await t.pump();
    yt.release();
    await pumpUntil(t, () => find.textContaining('Salvata come').evaluate().isNotEmpty);
    expect(find.textContaining('2 su 3', findRichText: true), findsOneWidget);
    expect((await playlists(t)).map((p) => p.name), ['Serate']);
    await h.dispose(t);
  });

  testWidgets('offline: the list reads, Play, Casuale and Salva are off with the reason, nothing is saved or asked', (t) async {
    await open(t, scale: 2, online: false, height: 1400);
    await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(enabled(t, 'Riproduci'), isFalse);
    expect(enabled(t, 'Salva'), isFalse);
    await t.tap(pill('Salva'), warnIfMissed: false);
    await t.pump();
    expect(yt.asked, isEmpty);
    expect(await playlists(t), isEmpty);
    expect(t.takeException(), isNull);
    expectTargets48(t);
    // «Riprova» once the network is back looks the rows up.
    net.online = true;
    await t.tap(find.text('Riprova'));
    await pumpUntil(t, () => yt.asked.isNotEmpty);
    await pumpUntil(t, () => enabled(t, 'Riproduci'));
    await h.dispose(t);
  });

  testWidgets('a row not found stays in the list, grey, with «Cerca»', (t) async {
    final sem = t.ensureSemantics();
    await open(t, scale: 2, hold: true, height: 2400);
    yt.gone.add('lmnopqrstuv');
    yt.release();
    await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-find')).evaluate().isNotEmpty);
    expect(find.text('Neon e pioggia'), findsOneWidget);
    expect(find.textContaining('non trovato'), findsWidgets);
    expect(find.text('Cerca'), findsOneWidget);
    expect(find.bySemanticsLabel('Cerca Neon e pioggia'), findsOneWidget);
    expect(t.takeException(), isNull);
    expectTargets48(t);
    await t.tap(find.byKey(const ValueKey('shared-row-find')));
    await t.pump();
    // The hand search takes the row's words, never the link.
    final box = ProviderScope.containerOf(t.element(find.byType(Scaffold).first));
    expect(box.read(searchPrefillProvider), 'Neon e pioggia Kenji');
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('lite build: the list and «Copia link»; no lookup is made', (t) async {
    await open(t, youtube: false, scale: 2, height: 2400);
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(pill('Riproduci'), findsNothing);
    expect(find.text('Copia link'), findsWidgets);
    await t.tap(find.text('Versione completa'));
    await t.pump();
    expect(opener.urls, [kReleasePageUrl]);
    expect(yt.asked, isEmpty);
    expect(t.takeException(), isNull);
    expectTargets48(t);
    await h.dispose(t);
  });

  testWidgets('only a few requests at once, and leaving the page stops them', (t) async {
    final many = SharedFragment(SharedKind.playlist, 'Many', [for (var i = 0; i < 12; i++) SharedRow.id('abcdefgh${i.toString().padLeft(3, '0')}')]);
    await open(t, f: many, hold: true);
    expect(yt.maxActive, lessThanOrEqualTo(4));
    final before = yt.asked.length;
    await t.pumpWidget(const SizedBox());
    yt.release();
    await t.runAsync(pumpEventQueue);
    expect(yt.asked.length, before, reason: 'no new request once the page is gone');
    await h.dispose(t);
  });

  group('a lookup that failed is not a missing song', () {
    const second = 'lmnopqrstuv';
    ProviderContainer box() => ProviderScope.containerOf(find.byType(Scaffold).first.evaluate().first);

    testWidgets('yt-dlp outdated: the row stays grey with «Riprova», the page says so, Salva saves nothing; Riprova asks again', (t) async {
      final sem = t.ensureSemantics();
      await open(t, hold: true);
      yt.failIds[second] = const YtException(YtErrorKind.toolOutdated);
      yt.release();
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-retry')).evaluate().isNotEmpty);
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      expect(find.textContaining('non trovato'), findsNothing, reason: 'it was not looked up, it is not missing');
      expect(find.textContaining('da ricontrollare'), findsOneWidget);
      expect(find.textContaining('Alcuni brani non sono stati controllati.', findRichText: true), findsOneWidget);
      expect(find.bySemanticsLabel('Riprova Neon e pioggia'), findsOneWidget);
      expect(t.takeException(), isNull);
      expectTargets48(t);
      expect(find.text('4:02'), findsNothing);
      await t.tap(pill('Salva'));
      final said = find.descendant(of: find.byType(SnackBar), matching: find.text('Alcuni brani non sono stati controllati.'));
      await pumpUntil(t, () => said.evaluate().isNotEmpty);
      expect(await playlists(t), isEmpty, reason: 'a partial list is not saved as the whole one');
      yt.failIds.clear();
      await t.tap(find.byKey(const ValueKey('shared-row-retry')));
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-retry')).evaluate().isEmpty);
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      expect(find.text('4:02'), findsOneWidget);
      expect(find.text('Riprova'), findsNothing, reason: 'neither the row button nor the note');
      sem.dispose();
      await h.dispose(t);
    });

    testWidgets('one slow row does not turn the page offline', (t) async {
      await open(t, hold: true);
      yt.failIds[second] = TimeoutException('slow');
      yt.release();
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-retry')).evaluate().isNotEmpty);
      expect(find.textContaining('Sei offline.', findRichText: true), findsNothing);
      expect(enabled(t, 'Riproduci'), isTrue);
      expect(enabled(t, 'Salva'), isTrue);
      await h.dispose(t);
    });

    testWidgets('a timeout while the network probe says down: the page goes offline', (t) async {
      await open(t, hold: true);
      net.online = false;
      yt.failIds[second] = TimeoutException('slow');
      yt.release();
      await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
      expect(enabled(t, 'Riproduci'), isFalse);
      await h.dispose(t);
    });

    testWidgets('every request failing like a dead network, probe or not: the page goes offline', (t) async {
      await open(t, hold: true);
      yt.failAll = const YtException(YtErrorKind.network);
      yt.release();
      await pumpUntil(t, () => find.textContaining('Sei offline.', findRichText: true).evaluate().isNotEmpty);
      await h.dispose(t);
    });

    testWidgets('sources paused after a 429: id rows wait, and ask once the pause is over', (t) async {
      var now = DateTime(2030);
      final cooldown = SourceCooldown(now: () => now)..trip(MediaKind.ytmSong);
      final gate = Completer<void>();
      await open(
        t,
        more: [
          collectionMatcherProvider.overrideWith((ref, page) {
            final m = CollectionMatcher(
              youtube: yt,
              cooldown: cooldown,
              limiter: WindowLimiter(perMinute: 100),
              library: () => null,
              trackById: (_) async => null,
              thresholds: () => const MatchThresholds(),
              wait: (_) => gate.future,
            );
            ref.onDispose(m.cancel);
            return m;
          }),
        ],
      );
      await t.pump(const Duration(milliseconds: 50));
      expect(yt.asked, isEmpty, reason: 'paused: no request');
      now = now.add(const Duration(minutes: 6));
      gate.complete();
      await pumpUntil(t, () => yt.asked.length == 3);
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      await h.dispose(t);
    });

    testWidgets('Riprova: what older requests answer afterwards does not turn the page offline', (t) async {
      await open(t, hold: true);
      await pumpUntil(t, () => yt.asked.length == 3);
      final n = box().read(sharedLookupProvider(SharedRef(_fragment)).notifier);
      n.retry(); // a new generation; nothing is asked again here
      yt.failAll = const YtException(YtErrorKind.network);
      yt.release();
      await t.runAsync(pumpEventQueue);
      await t.pump();
      final lookup = box().read(sharedLookupProvider(SharedRef(_fragment)));
      expect(lookup.offline, isFalse);
      expect(lookup.failed, isEmpty);
      await h.dispose(t);
    });

    testWidgets('the spinner of a row being linked turns once every 0.9 s', (t) async {
      await open(t, hold: true);
      final turn = t.widget<RotationTransition>(find.byKey(const ValueKey('shared-row-spinner')).first);
      expect((turn.turns as AnimationController).duration, const Duration(milliseconds: 900));
      yt.release();
      await h.dispose(t);
    });

    testWidgets('a missing row of an old link has no words to search: no «Cerca»', (t) async {
      await open(t, hold: true, f: const SharedFragment(SharedKind.playlist, 'Old', [SharedRow.id('abcdefghijk')]));
      yt.gone.add('abcdefghijk');
      yt.release();
      await pumpUntil(t, () => find.textContaining('non trovato').evaluate().isNotEmpty);
      expect(find.byKey(const ValueKey('shared-row-find')), findsNothing);
      await h.dispose(t);
    });
  });

  group('now playing row', () {
    final first = ytmSong('abcdefghijk', 'x').indexKey;

    Future<void> openWith(WidgetTester t, {String? playing, bool running = true, bool reduce = false}) async {
      await open(
        t,
        home: Builder(
          builder: (c) => MediaQuery(
            data: MediaQuery.of(c).copyWith(disableAnimations: reduce),
            child: OnlinePlaylistScreen(OnlineCollectionRef.shared(_fragment)),
          ),
        ),
        more: [
          sharedPlayingKeyProvider.overrideWithValue(playing),
          isPlayingProvider.overrideWith((ref) => Stream.value(running)),
        ],
      );
      await pumpUntil(t, () => find.byKey(const ValueKey('shared-row-spinner')).evaluate().isEmpty);
      await t.pump();
      await t.pump(const Duration(milliseconds: 20));
    }

    testWidgets('the bars are on the playing row only and move while it plays', (t) async {
      await openWith(t, playing: first);
      expect(find.byType(EqualizerBars), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('shared-row-0')), matching: find.byType(EqualizerBars)), findsOneWidget);
      expect(t.binding.transientCallbackCount, greaterThan(0));
      await h.dispose(t);
    });

    testWidgets('no row playing: no bars and nothing animates', (t) async {
      await openWith(t);
      expect(find.byType(EqualizerBars), findsNothing);
      expect(t.binding.transientCallbackCount, 0);
      await h.dispose(t);
    });

    testWidgets('paused: the bars stay, still', (t) async {
      await openWith(t, playing: first, running: false);
      expect(find.byType(EqualizerBars), findsOneWidget);
      expect(t.binding.transientCallbackCount, 0);
      await h.dispose(t);
    });

    testWidgets('reduced motion: the bars stay, still, also while playing', (t) async {
      await openWith(t, playing: first, reduce: true);
      expect(find.byType(EqualizerBars), findsOneWidget);
      expect(t.binding.transientCallbackCount, 0);
      await h.dispose(t);
    });
  });

  group('handleSharedPage', () {
    Future<void> go(WidgetTester t, SharedText s) async {
      await open(
        t,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(onPressed: () => handleSharedPage(context, ref, s), child: const Text('go')),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    testWidgets('a list opens its page at once, with no question, and saves nothing', (t) async {
      await go(t, const SharedCollection(_fragment));
      expect(find.text('Playlist condivisa'), findsOneWidget);
      expect(find.text('Salva in Libreria'), findsNothing);
      expect(find.text('Annulla'), findsNothing);
      expect(await playlists(t), isEmpty);
      await h.dispose(t);
    });

    testWidgets('a track opens the track page', (t) async {
      await go(t, const SharedCollection(SharedFragment(SharedKind.track, 'Song', [_meta])));
      expect(find.text('Brano condiviso'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('a bad link says so; its button opens our own share page, never an address from the link', (t) async {
      await go(t, const InvalidShareLink());
      expect(find.text('Link di condivisione non valido'), findsOneWidget);
      await t.tap(find.text('Apri la pagina'));
      await t.pump();
      expect(opener.urls, [kSharePageUrl]);
      await h.dispose(t);
    });
  });
}
