// Characterization (230.6). Phase 236 changes this screen (F-1512, F-1513): keep these keys, tests
// and the data tests below must keep passing or be updated on purpose.
// Keys to keep: group-row-<mainId>, separate-<aliasId>, split-all-<mainId>,
// pair-<a>-<b>, unmark-<a>-<b>.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/follow_repository.dart';
import 'package:codecore/providers/artist_merge_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/ui/screens/online/merged_profiles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:codecore/data/repositories/artist_alias_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/ui/screens/settings/merged_artists_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  Future<(Harness, ArtistAliasRepository)> open(WidgetTester tester, {bool data = true, Future<void> Function(AppDatabase)? seed}) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final repo = ArtistAliasRepository(h.db);
    if (data) {
      await tester.runAsync(() async {
        await repo.merge('UCa', 'UCb');
        await repo.merge('UCa', 'UCc');
        await repo.markNotSame('UCx', 'UCy');
      });
    }
    if (seed != null) await tester.runAsync(() => seed(h.db));
    await h.pump(tester, const MergedArtistsScreen());
    await _settle(tester);
    return (h, repo);
  }

  testWidgets('lists the groups and the different pairs; «Separa» splits one profile', (tester) async {
    final (h, repo) = await open(tester);
    expect(find.byKey(const ValueKey('group-row-UCa')), findsOneWidget);
    expect(find.text('Principale'), findsOneWidget);
    expect(find.byKey(const ValueKey('pair-UCx-UCy')), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('separate-UCb'))).height, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const ValueKey('separate-UCb')));
    await _settle(tester);
    expect(await tester.runAsync(() => repo.groupOf('UCa')), ['UCa', 'UCc']);
    expect(await tester.runAsync(() => repo.isNotSame('UCa', 'UCb')), isTrue);
    await h.dispose(tester);
  });

  testWidgets('«Separa tutto» breaks the group; «Rimuovi» frees a different pair', (tester) async {
    final (h, repo) = await open(tester);
    await tester.tap(find.byKey(const ValueKey('unmark-UCx-UCy')));
    await _settle(tester);
    expect(await tester.runAsync(() => repo.isNotSame('UCx', 'UCy')), isFalse);
    expect(find.byKey(const ValueKey('pair-UCx-UCy')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('split-all-UCa')));
    await _settle(tester);
    expect(await tester.runAsync(() => repo.groupOf('UCa')), ['UCa']);
    await h.dispose(tester);
  });

  testWidgets('the different pairs show the names known locally, never the raw id', (tester) async {
    final (h, _) = await open(tester, seed: (db) async {
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(ytmId: 'UCx', name: 'Name X', excluded: const Value(true)));
      await db.into(db.artistLookups).insert(ArtistLookupsCompanion.insert(
          artistKey: 'k', name: 'y', status: 0, checkedAt: 1, ytmId: const Value('UCy'), ytmName: const Value('Name Y')));
    });
    expect(find.text('Name X'), findsOneWidget);
    expect(find.text('Name Y'), findsOneWidget);
    expect(find.text('UCx'), findsNothing);
    expect(find.textContaining('UC'), findsNothing, reason: 'no raw id on screen');
    expect(find.text('Profilo sconosciuto'), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('a merged profile with no known name reads as «Altro profilo di <principale>»', (tester) async {
    final (h, _) = await open(tester, seed: (db) async {
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(ytmId: 'UCa', name: 'Main Name'));
    });
    expect(find.text('Altro profilo di Main Name'), findsNWidgets(2));
    expect(find.text('UCb'), findsNothing);
    expect(find.text('3 profili'), findsOneWidget);
    expect(find.textContaining('Uniti il'), findsNWidgets(2));
    await h.dispose(tester);
  });

  testWidgets('nothing merged: a clear empty state', (tester) async {
    final (h, _) = await open(tester, data: false);
    expect(find.text('Nessun artista unito.'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a row keeps its tap action and a «Separa» button for TalkBack', (tester) async {
    final (h, _) = await open(tester);
    final handle = tester.ensureSemantics();
    final row = tester.getSemantics(find.descendant(of: find.byKey(const ValueKey('group-row-UCb')), matching: find.byType(Text)).first);
    expect(row.label, contains('Profilo sconosciuto'));
    expect(find.bySemanticsLabel('Separa'), findsWidgets);
    expect(tester.getSemantics(find.byKey(const ValueKey('group-row-UCb'))).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
    await h.dispose(tester);
  });

  testWidgets('buttons have a label and a 48 dp target', (tester) async {
    final (h, _) = await open(tester);
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await h.dispose(tester);
  });

  // Phase 236 may change the shape of what these return (F-1512).
  group('data behind the page', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('mergedGroupsProvider: main first, then its aliases, groups in table order', () async {
      final repo = ArtistAliasRepository(db);
      await repo.merge('UCa', 'UCb');
      await repo.merge('UCa', 'UCc');
      await repo.merge('UCm', 'UCn');
      final c = ProviderContainer(overrides: [artistAliasRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(mergedGroupsProvider, (_, _) {}); // autoDispose: keep it alive while loading
      final groups = await c.read(mergedGroupsProvider.future);
      expect(groups, [['UCa', 'UCb', 'UCc'], ['UCm', 'UCn']]);
    });

    test('watchProfiles: lookups first, then followed (also excluded) which win; thumb falls back; no id or name left out', () async {
      await db.into(db.artistLookups).insert(ArtistLookupsCompanion.insert(
          artistKey: 'k1', name: 'n1', status: 0, checkedAt: 1, ytmId: const Value('UC1'), ytmName: const Value('Lookup One'), thumbUrl: const Value('t1')));
      await db.into(db.artistLookups).insert(ArtistLookupsCompanion.insert(
          artistKey: 'k2', name: 'n2', status: 0, checkedAt: 1, ytmId: const Value('UC2'), ytmName: const Value('Lookup Two')));
      await db.into(db.artistLookups).insert(ArtistLookupsCompanion.insert(artistKey: 'k3', name: 'n3', status: 0, checkedAt: 1));
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(ytmId: 'UC1', name: 'Followed One'));
      await db.into(db.followedArtists).insert(FollowedArtistsCompanion.insert(ytmId: 'UC9', name: 'Excluded Nine', excluded: const Value(true)));
      final p = await FollowRepository(db).watchProfiles().first;
      expect({for (final e in p.entries) e.key: e.value.name}, {'UC1': 'Followed One', 'UC2': 'Lookup Two', 'UC9': 'Excluded Nine'});
      expect(p.keys.toList(), ['UC1', 'UC2', 'UC9']);
      expect(p['UC1']!.thumbUrl, 't1');
      expect([p['UC1']!.followed, p['UC2']!.followed, p['UC9']!.followed], [true, false, false]);
    });

    test('watchMergedAt: the merge date of each alias', () async {
      final repo = ArtistAliasRepository(db);
      await repo.merge('UCa', 'UCb', createdAt: 1000);
      await repo.merge('UCa', 'UCc', createdAt: 2000);
      expect(await repo.watchMergedAt().first, {'UCb': 1000, 'UCc': 2000});
    });
  });

  testWidgets('the profiles sheet: heading, «Profilo sconosciuto» instead of the id, «Separa» by semantics', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await Harness.create(tester);
    final repo = ArtistAliasRepository(h.db);
    await tester.runAsync(() => repo.merge('UCa', 'UCb'));
    await h.pump(tester, const Scaffold(body: MergedProfilesSheet(head: 'UCa')), extraOverrides: [
      artistPageProvider.overrideWith((ref, id) => throw StateError('not loaded')),
    ]);
    await _settle(tester);
    expect(find.textContaining('UC'), findsNothing);
    expect(find.text('Profilo sconosciuto'), findsNWidgets(2));
    expect(tester.getSemantics(find.text('Profili uniti')), isSemantics(isHeader: true));
    tester.semantics.tap(find.semantics.byLabel(RegExp('Separa: Profilo sconosciuto')).last);
    await _settle(tester);
    expect(await tester.runAsync(() => repo.groupOf('UCa')), ['UCa']);
    handle.dispose();
    await h.dispose(tester);
  });
}
