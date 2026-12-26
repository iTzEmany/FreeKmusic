import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/repositories/follow_repository.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/releases_support.dart';
import '../support/wait_until.dart';

const _abba = YtmArtistRef(id: 'UCa', name: 'Abba');
const _bjork = YtmArtistRef(id: 'UCb', name: 'Björk');
const _cure = YtmArtistRef(id: 'UCc', name: 'Cure');

void main() {
  late Harness h;

  Future<void> open(WidgetTester tester, Size size, Future<void> Function(Harness h) seed, {double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    await tester.runAsync(() => seed(h));
    await h.pump(tester, const FollowedArtistsScreen(), textScale: textScale);
    await pumpUntil(tester, () => find.byKey(const ValueKey('sort-button')).evaluate().isNotEmpty);
  }

  /// Followed in the order Cure, Abba, Björk; Abba muted; Björk has one new release.
  Future<void> seed(Harness h) async {
    var at = 0;
    final follows = FollowRepository(h.db, now: () => ++at);
    await follows.follow(_cure);
    await follows.follow(_abba);
    await follows.follow(_bjork);
    await follows.setMuted('UCa', true);
    await seedNewRelease(h.db, _bjork, 'MPREb_1', 'Post');
    await follows.markChecked('UCc');
  }

  List<String> names(WidgetTester tester) {
    final found = [
      for (final n in ['Abba', 'Björk', 'Cure'])
        if (find.text(n).evaluate().isNotEmpty) n,
    ];
    return found..sort((a, b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy));
  }

  testWidgets('search ignores accents; both orders keep the muted artist last', (tester) async {
    await open(tester, const Size(500, 1000), seed);
    await pumpUntil(tester, () => find.text('1 uscita nuova').evaluate().isNotEmpty);
    expect(find.text('Nessuna novità'), findsOneWidget);
    expect(names(tester), ['Björk', 'Cure', 'Abba']);

    await tester.tap(find.byKey(const ValueKey('sort-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguiti da poco').last);
    await tester.pumpAndSettle();
    await pumpUntil(tester, () => names(tester).join() == 'BjörkCureAbba');
    await tester.tap(find.byKey(const ValueKey('sort-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguiti da poco').last); // same again: oldest first
    await tester.pumpAndSettle();
    expect(names(tester), ['Cure', 'Björk', 'Abba']);

    await tester.enterText(find.byType(TextField), 'bjork');
    await tester.pump(const Duration(seconds: 1)); // the field's debounce
    await tester.pumpAndSettle();
    expect(names(tester), ['Björk']);
    expect(find.text('1 artista'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump(const Duration(seconds: 1)); // the field's debounce
    await tester.pumpAndSettle();
    expect(find.text('Nessun risultato per “zz”'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a failed read offers «Riprova»', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    await h.pump(
      tester,
      const FollowedArtistsScreen(),
      extraOverrides: [followedArtistsProvider.overrideWith((ref) => Stream.error(StateError('x')))],
    );
    await pumpUntil(tester, () => find.text('Riprova').evaluate().isNotEmpty);
    await h.dispose(tester);
  });

  testWidgets('200 % on 360 dp: nothing overflows, also for a not found artist', (tester) async {
    await open(tester, const Size(360, 800), textScale: 2, (h) async {
      await seed(h);
      for (var i = 0; i < kMaxNotFound; i++) {
        await FollowRepository(h.db).markChecked('UCc', error: kArtistNotFound);
      }
    });
    expect(find.text('Non trovato'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
