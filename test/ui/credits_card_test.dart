import 'dart:async';
import 'dart:convert';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/cache_for.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/artist_link_resolver.dart';
import 'package:codecore/core/online/credits.dart';
import 'package:codecore/services/online/catalog/curiosity_finder.dart';
import 'package:codecore/services/online/enrich/enrich_engine.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/now_playing/credits_panel.dart';
import 'package:codecore/providers/credits_providers.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/credits_section.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

class _Finder extends Fake implements CuriosityFinder {
  @override
  Future<CuriosityPair> find(
    String title,
    String artist,
    String lang, {
    String? isrc,
    int durationMs = 0,
    cancel,
  }) async => const CuriosityPair();
}

/// Stands for the network: counts the requests and saves [onAsk]'s credits.
class _Service extends Fake implements EnrichEngine {
  _Service(this.repo, this.onAsk);

  final CreditsRepository repo;
  final Future<PartOutcome> Function(CreditsRepository) onAsk;
  var asked = 0;
  bool? lastForce;
  Set<EnrichPart>? lastParts;

  @override
  Future<Map<EnrichPart, PartOutcome>> completeOne(
    int trackId,
    Set<EnrichPart> parts, {
    bool force = false,
    cancel,
  }) async {
    asked++;
    lastForce = force;
    lastParts = parts;
    return {EnrichPart.credits: await onAsk(repo)};
  }
}

List<TrackCreditsCompanion> _credits(int id, int n) => [
  for (var i = 0; i < n; i++)
    TrackCreditsCompanion.insert(
      trackId: id,
      name: 'Person $i',
      nameKey: 'person $i',
      role: 'producer',
      source: 'deezer',
    ),
];

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;
  late Track track;

  Future<void> open(
    WidgetTester tester, {
    int credits = 0,
    TrackDetails? details,
    bool setting = false,
    Future<PartOutcome> Function(CreditsRepository)? onAsk,
    DateTime? noneAt,
    double textScale = 1,
    Stream<TrackCreditsData> Function()? read,
    ValueNotifier<bool>? shown,
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    track = (await tester.runAsync(
      () => h.db.select(h.db.tracks).getSingle(),
    ))!;
    final repo = CreditsRepository(h.db);
    await tester.runAsync(() async {
      await h.store.writeSettings(
        h.store.readSettings().copyWith(creditsDetails: setting),
      );
      await repo.save(
        track.id,
        _credits(track.id, credits),
        TrackEnrichCompanion(
          trackId: Value(track.id),
          details: Value(details == null ? null : _json(details)),
          creditsNoneAt: Value(noneAt?.millisecondsSinceEpoch),
        ),
      );
    });
    _service = _Service(repo, onAsk ?? (_) async => PartOutcome.found);
    await h.pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Theme(
            data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: shown == null
                  ? CreditsPanel(track: track)
                  : ValueListenableBuilder(
                      valueListenable: shown,
                      builder: (_, v, _) => v ? CreditsPanel(track: track) : const SizedBox.shrink(),
                    ),
            ),
          ),
        ),
      ),
      extraOverrides: [
        enrichEngineProvider.overrideWithValue(_service),
        curiosityFinderProvider.overrideWithValue(_Finder()),
        if (read != null) trackCreditsProvider.overrideWith((ref, id) => read()),
      ],
    );
    await _settle(tester);
  }

  testWidgets('12 people: 8 rows and «Mostra tutti (12)», then all 12', (
    tester,
  ) async {
    await open(tester, credits: 12);
    expect(find.textContaining(RegExp(r'Person \d')), findsNWidgets(8));
    expect(find.text('12 persone'), findsOneWidget);
    await tester.tap(find.text('Mostra tutti (12)'));
    await tester.pump();
    expect(find.textContaining(RegExp(r'Person \d'), skipOffstage: false), findsNWidgets(12));
    expect(find.text('Mostra tutti (12)'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a role heading has more air above than two people have between them', (tester) async {
    h = await Harness.create(tester, tracks: 0);
    await h.pump(
      tester,
      Scaffold(
        body: CreditsSection([
          TrackCredit('Ann', 'composer', 'deezer'),
          TrackCredit('Bob', 'composer', 'deezer'),
          TrackCredit('Cid', 'producer', 'deezer'),
        ], null, panel: true),
      ),
    );
    Rect text(String s) => tester.getRect(find.text(s));
    final roles = find.text('Compositore');
    final between = text('Bob').top - tester.getRect(roles.first).bottom;
    final above = tester.getRect(find.byType(PanelSubhead).last).top - tester.getRect(roles.last).bottom;
    expect(above, greaterThan(between + 4));
    await h.dispose(tester);
  });

  testWidgets('loading: a state and skeleton rows, never blank', (tester) async {
    final never = StreamController<TrackCreditsData>();
    await open(tester, read: () => never.stream);
    expect(find.text('Aggiorno i crediti…'), findsOneWidget);
    expect(find.byType(Skeleton), findsOneWidget);
    await h.dispose(tester);
    unawaited(never.close());
  });

  testWidgets('200 % at 360 dp: no overflow, every button at least 48x48', (tester) async {
    await open(tester, credits: 12, setting: true, textScale: 2, details: const TrackDetails(
      bpm: 120, label: 'Some Very Long Record Label Name Inc', copyright: '(c) 2020 a long holder', explicit: true,
    ));
    tester.view.physicalSize = const Size(360, 3000);
    await tester.pump();
    expect(tester.takeException(), isNull);
    for (final b in [find.byType(TextButton), find.byType(OutlinedButton)]) {
      expect(b, findsOneWidget);
      expect(tester.getSize(b).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(b).height, greaterThanOrEqualTo(48));
    }
    await h.dispose(tester);
  });

  testWidgets('long names and roles at 320 dp do not overflow', (tester) async {
    await open(tester, credits: 0);
    await h.dispose(tester);
    tester.view.physicalSize = const Size(320, 1200);
    h = await Harness.create(tester, tracks: 0);
    await h.pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: CreditsSection(
            [
              TrackCredit(
                'A very long artist name that keeps going and going forever',
                'producer',
                'deezer',
              ),
              TrackCredit(
                'A very long artist name that keeps going and going forever',
                'some role nobody translated yet at all',
                'deezer',
              ),
            ],
            const TrackDetails(
              bpm: 120,
              label: 'Some Very Long Record Label Name Inc',
              copyright: '(c) 2020 a long copyright holder name',
              explicit: true,
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('a library song shows no raw Deezer BPM: the details have it with its source', (tester) async {
    await open(tester, details: const TrackDetails(bpm: 120, label: 'Big Label'));
    expect(find.text('Big Label'), findsOneWidget);
    expect(find.textContaining('BPM'), findsNothing);
    expect(find.text('120'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('details without bpm: no BPM, the rest is there', (tester) async {
    await open(
      tester,
      details: const TrackDetails(label: 'Big Label', explicit: true),
    );
    expect(find.textContaining('BPM'), findsNothing);
    expect(find.text('Etichetta'), findsOneWidget);
    expect(find.text('Big Label'), findsOneWidget);
    expect(find.text('Esplicito'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('labelled 48 dp rows; full dates in the medium form, partial ones as they are', (tester) async {
    await open(
      tester,
      details: const TrackDetails(
        copyright: '(c) Holder',
        recordType: 'album',
        digitalReleaseDate: '2025-03-14',
        physicalReleaseDate: '1975-11',
      ),
    );
    for (final s in ['Copyright', '(c) Holder', 'Tipo', 'Album', '14 mar 2025', '1975-11']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    final row = find.ancestor(of: find.text('Tipo'), matching: find.byType(Container)).first;
    expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    await h.dispose(tester);
  });

  testWidgets('a person has a 40 dp avatar, a bold name and a chevron', (tester) async {
    await open(tester, credits: 1);
    expect(tester.getSize(find.byType(ArtistAvatar)), const Size(40, 40));
    expect(tester.widget<Text>(find.text('Person 0')).style!.fontWeight, FontWeight.w600);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('nothing to show: says so, and no «Aggiorna» without the setting', (tester) async {
    await open(tester);
    expect(find.text('Nessun credito per questo brano'), findsOneWidget);
    expect(find.text('Aggiorna'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('setting off: no refresh button', (tester) async {
    await open(tester, credits: 1);
    expect(find.text('Aggiorna'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'refresh after «searched, nothing» asks again and shows the new credits',
    (tester) async {
      await open(
        tester,
        setting: true,
        noneAt: DateTime.now().subtract(const Duration(days: 1)),
        onAsk: (repo) async {
          await repo.saveCredits(track.id, _credits(track.id, 2));
          return PartOutcome.found;
        },
      );
      expect(find.text('Person 0'), findsNothing);
      await tester.tap(find.text('Aggiorna'));
      await _settle(tester);
      expect(_service.asked, 1);
      expect(_service.lastForce, isTrue);
      expect(find.text('Person 0'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'refresh is a manual command: it redoes the curiosities whatever the automatic switch says',
    (tester) async {
      await open(tester, credits: 1, setting: true);
      await tester.tap(find.text('Aggiorna'));
      await _settle(tester);
      expect(_service.lastParts, {EnrichPart.credits, EnrichPart.curio});
      expect(_service.lastForce, isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets('refresh that fails: error state, old credits stay', (tester) async {
    await open(
      tester,
      credits: 2,
      setting: true,
      onAsk: (_) async => throw Exception('net'),
    );
    await tester.tap(find.text('Aggiorna'));
    await _settle(tester);
    expect(find.text('Aggiornamento non riuscito'), findsOneWidget);
    expect(find.textContaining('I crediti già salvati'), findsOneWidget);
    expect(find.text('Person 1'), findsOneWidget);
    await h.dispose(tester);
  });

  Future<void> see(WidgetTester tester, Finder f) => pumpUntil(tester, () => f.evaluate().isNotEmpty, reason: '$f');

  testWidgets('a refresh outlives a tab change: not repeated, and its failure is shown', (tester) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final gate = Completer<PartOutcome>();
    await open(tester, credits: 1, setting: true, shown: shown, onAsk: (_) => gate.future);
    await tester.tap(find.text('Aggiorna'));
    await tester.pump();
    shown.value = false;
    await tester.pump();
    shown.value = true;
    await see(tester, find.byType(CircularProgressIndicator));
    await tester.tap(find.text('Aggiorna'), warnIfMissed: false);
    await tester.pump();
    expect(_service.asked, 1);
    shown.value = false;
    await tester.pump();
    gate.complete(PartOutcome.failed);
    await tester.pump();
    shown.value = true;
    await see(tester, find.text('Aggiornamento non riuscito'));
    expect(_service.asked, 1);
    await h.dispose(tester);
  });

  testWidgets('a refresh is still running after a panel closed for more than the cache time', (tester) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final gate = Completer<PartOutcome>();
    await open(tester, credits: 1, setting: true, shown: shown, onAsk: (_) => gate.future);
    await tester.tap(find.text('Aggiorna'));
    await tester.pump();
    shown.value = false;
    await tester.pump();
    await tester.pump(kFamilyCache + const Duration(seconds: 1));
    shown.value = true;
    await see(tester, find.byType(CircularProgressIndicator));
    expect(_service.asked, 1);
    gate.complete(PartOutcome.failed);
    await see(tester, find.text('Aggiornamento non riuscito'));
    await h.dispose(tester);
  });

  testWidgets('no credits yet: a refresh shows loading; refused shows the error; «Riprova» hides it', (tester) async {
    var gate = Completer<PartOutcome>();
    await open(tester, setting: true, onAsk: (_) => gate.future);
    await tester.tap(find.text('Aggiorna'));
    await tester.pump();
    expect(find.text('Aggiorno i crediti…'), findsOneWidget);
    gate.complete(PartOutcome.limited);
    await see(tester, find.text('Aggiornamento non riuscito'));
    gate = Completer<PartOutcome>();
    await tester.tap(find.text('Riprova'));
    await tester.pump();
    expect(find.text('Aggiornamento non riuscito'), findsNothing);
    expect(find.text('Aggiorno i crediti…'), findsOneWidget);
    gate.complete(PartOutcome.found);
    await see(tester, find.text('Nessun credito per questo brano'));
    await h.dispose(tester);
  });

  testWidgets('credits that cannot be read: the error, and «Riprova» reads again', (tester) async {
    var broken = true;
    await open(tester, read: () => broken
        ? Stream.error(StateError('db'))
        : Stream.value((credits: const <TrackCredit>[], details: null)));
    await see(tester, find.text('Aggiornamento non riuscito'));
    expect(find.text('Aggiorno i crediti…'), findsNothing);
    broken = false;
    await tester.tap(find.text('Riprova'));
    await see(tester, find.text('Nessun credito per questo brano'));
    await h.dispose(tester);
  });

  group('names are links', () {
    final resolver = ArtistLinkResolver(
      library: (n) async => n == 'In Library'
          ? const ArtistSummary(
              key: 'k',
              name: 'In Library',
              trackCount: 1,
              albumCount: 1,
            )
          : null,
      search: (n) async => [YtmArtistRef(id: 'UC1', name: n)],
    );

    Future<void> tapName(WidgetTester tester, String name) async {
      h = await Harness.create(tester, tracks: 0);
      await h.pump(
        tester,
        const AppShell(),
        extraOverrides: [
          artistLinkResolverProvider.overrideWithValue(resolver),
          artistPageProvider.overrideWith(
            (ref, id) => Future<Never>.delayed(const Duration(days: 1)),
          ),
        ],
      );
      final ctx = tester.element(find.byType(AppShell));
      Navigator.of(ctx, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: CreditsSection([
              TrackCredit(name, 'producer', 'deezer'),
            ], null),
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text(name));
      await _settle(tester);
    }

    testWidgets('a library artist opens the local page', (tester) async {
      await tapName(tester, 'In Library');
      expect(find.byType(ArtistDetailScreen), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('an artist not in the library opens the online page', (
      tester,
    ) async {
      await tapName(tester, 'Stranger');
      expect(find.byType(ArtistPageScreen), findsOneWidget);
      await h.dispose(tester);
    });
  });
}

late _Service _service;

String _json(TrackDetails d) => jsonEncode(d.toJson());
