import 'package:codecore/core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import 'package:codecore/data/db/tables.dart' show TombstoneKind;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/ui/screens/share/sync_preview_dialog.dart';
import 'package:codecore/ui/screens/share/sync_setting_labels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/db/app_database.dart' show PlaylistsCompanion;
import 'package:drift/drift.dart' show Value;
import 'package:codecore/ui/theme/tokens.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

RemotePlaylist _remote(String uuid, String name, int at, List<String> titles) =>
    RemotePlaylist(
        uuid: uuid,
        name: name,
        createdAt: 1,
        updatedAt: at,
        items: [for (final t in titles) TrackRef(title: t, relPath: '$t.mp3')]);

LocalPlaylist _local(String uuid, String name, int at, List<int> ids) =>
    LocalPlaylist(id: 1, uuid: uuid, name: name, updatedAt: at, trackIds: ids);

int? _resolve(TrackRef r) => const {'a': 1, 'b': 2, 'c': 3}[r.title];

void main() {
  test('every synced setting has a label', () {
    expect(syncSettingLabels.keys.toSet(), syncedSettingKeys);
  });

  testWidgets('shows the counts and one line per playlist that will change', (tester) async {
    final h = await Harness.create(tester);
    final plan = planSync(
      [_local('u2', 'Gym', 10, [1, 2]), _local('u3', 'Newer here', 90, [1])],
      [
        _remote('u1', 'Road', 5, ['a', 'x']),
        _remote('u2', 'Gym', 20, ['c', 'a']),
        _remote('u3', 'Newer here', 50, ['b']),
      ],
      _resolve,
    );
    SyncChoice? result;
    await h.pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showSyncPreview(context, plan, name: 'Pc', canAsk: true),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Sincronizza con Pc'), findsOneWidget);
    expect(find.text('1 playlist nuova, 1 aggiornata, 1 brano mancante'), findsOneWidget);
    expect(find.text('Road'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Newer here'), findsNothing, reason: 'it stays as it is: only counted');
    expect(find.textContaining('1 playlist è più recente qui'), findsOneWidget);
    expect(find.textContaining('1 brano rimosso'), findsOneWidget, reason: 'Gym loses «b»');
    expect(find.text('Rimuovi 1 e chiedi i mancanti'), findsOneWidget);

    expect(find.text('1 brano uscirà da «Gym» su questo dispositivo'), findsOneWidget);
    await tester.tap(find.text('Applica e rimuovi 1'));
    await tester.pumpAndSettle();
    expect(result!.decision, SyncDecision.apply);
    await h.dispose(tester);
  });

  testWidgets('asking for the missing tracks returns that decision', (tester) async {
    final h = await Harness.create(tester);
    final plan = planSync([], [_remote('u1', 'Road', 5, ['a', 'x'])], _resolve);
    SyncChoice? result;
    await h.pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showSyncPreview(context, plan, name: 'Pc', canAsk: true),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chiedi i brani mancanti'));
    await tester.pumpAndSettle();
    expect(result!.decision, SyncDecision.applyAndAsk);
    await h.dispose(tester);
  });

  testWidgets('nothing to do: says so and only offers Close; no ask button without a transport', (tester) async {
    final h = await Harness.create(tester);
    final plan = planSync(
      [_local('u1', 'Road', 10, [1])],
      [_remote('u1', 'Road', 10, ['a', 'x'])],
      _resolve,
    );
    await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: plan, name: 'Pc')));
    expect(find.text('1 brano mancante'), findsOneWidget, reason: 'still told what is missing');
    expect(find.text('Applica'), findsNothing);
    expect(find.text('Chiedi i brani mancanti'), findsNothing);
    expect(find.text('Chiudi'), findsOneWidget);

      final empty = planSync([], const [], _resolve);
      await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: empty, name: 'Pc')));
      expect(find.text('Le playlist sono già allineate'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  Future<void> open(WidgetTester tester, Harness h, SyncPlan plan, void Function(SyncChoice?) done,
      {bool mine = true, double textScale = 1}) async {
    await h.pump(
      tester,
      textScale: textScale,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => done(await showSyncPreview(context, plan, name: 'Pc', mine: mine)),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  final tomb = TombstoneData(kind: TombstoneKind.favoriteAlbum, key: 'a|b', deletedAt: 5);
  final plan = SyncPlan(
    [],
    CollectionPlan(
      favoriteAdds: const [FavoriteCollectionData(kind: 'album', key: 'c|d', addedAt: 1)],
      deletes: [tomb, TombstoneData(kind: TombstoneKind.playlist, key: 'u9', deletedAt: 5)],
      settings: const [SettingChange('theme', 'notte', 'chiaro'), SettingChange('autoLyrics', true, false)],
      tables: TablesBundle(plays: [PlayEntry(ref: TrackRef(title: 'a'), playedAt: 1)]),
    ),
  );

  testWidgets('collections: additions and removals by type, incoming tables, removing button', (tester) async {
    final h = await Harness.create(tester);
    SyncChoice? result;
    var closed = false;
    await open(tester, h, plan, (c) {
      result = c;
      closed = true;
    });
    expect(find.text('1 playlist rimossa'), findsOneWidget);
    expect(find.text('1 preferito aggiunto'), findsOneWidget);
    expect(find.text('1 preferito rimosso'), findsOneWidget);
    expect(find.text('In arrivo: 1 ascolto'), findsOneWidget);
    expect(find.text('Applica e rimuovi 2'), findsOneWidget, reason: 'explicit about removals');
    expect(find.text('Applica'), findsNothing);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull, reason: 'cancelling applies nothing');
    await h.dispose(tester);
  });

  testWidgets('a plan whose only change is trims lists them and is not «up to date»', (tester) async {
    final h = await Harness.create(tester);
    final only = SyncPlan([], CollectionPlan(tables: TablesBundle(trims: [
      for (var i = 0; i < 3; i++) TrimEntry(ref: TrackRef(title: 't$i'), startMs: 1000, at: 5),
    ])));
    await open(tester, h, only, (c) {});
    expect(find.text('In arrivo: 3 tagli di brani'), findsOneWidget);
    expect(find.text('Le playlist sono già allineate'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a plan whose only change is one correction names it and is not «up to date»', (tester) async {
    final h = await Harness.create(tester);
    final only = SyncPlan([], CollectionPlan(tables: const TablesBundle(traits: [
      TraitsEntry(ref: TrackRef(title: 't'), manual: ManualTraits(bpm: 120, updatedAt: 5)),
    ])));
    await open(tester, h, only, (c) {});
    expect(find.text('In arrivo: 1 correzione di ritmo, voce e lingua'), findsOneWidget);
    expect(find.text('Le playlist sono già allineate'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('settings: none picked by default, only the ticked ones are returned', (tester) async {
    final h = await Harness.create(tester);
    SyncChoice? result;
    await open(tester, h, plan, (c) => result = c);
    expect(find.text('qui: Colore d’accento, lì: x'), findsNothing);
    expect(find.text('Tema'), findsOneWidget);
    expect(find.text('qui: Notte viola, lì: Chiaro'), findsOneWidget);
    expect(find.text('qui: attivo, lì: disattivo'), findsOneWidget);
    expect(tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).any((c) => c.value == true), isFalse);
    await tester.ensureVisible(find.text('Testi automatici'));
    await tester.tap(find.text('Testi automatici'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Applica e rimuovi 2'));
    await tester.pumpAndSettle();
    expect(result!.settings, {'autoLyrics'});
    await h.dispose(tester);
  });

  for (final ticked in [true, false]) {
    testWidgets('the download pair is one row, ${ticked ? 'ticked: the pair of the other device' : 'unticked: nothing'}',
        (tester) async {
      final h = await Harness.create(tester);
      const here = AppSettings(downloadFormat: DownloadFormat.original, downloadQuality: AudioQuality.low);
      const there = AppSettings(downloadFormat: DownloadFormat.m4a, downloadQuality: AudioQuality.high);
      final changes = planSettings(syncedSettings(here), syncedSettings(there));
      SyncChoice? result;
      await open(tester, h, SyncPlan([], CollectionPlan(settings: changes)), (c) => result = c);
      ProviderScope.containerOf(tester.element(find.byType(SyncPreviewSheet)))
          .read(settingsProvider.notifier)
          .update((_) => here);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsOneWidget);
      expect(find.text('qui: Risparmia spazio, lì: M4A'), findsOneWidget);
      if (ticked) await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Applica'));
      await tester.pumpAndSettle();
      final got = applySettings(here, [for (final c in changes) if (result!.settings.contains(c.key)) c]);
      expect(
        (got.downloadFormat, got.downloadQuality),
        ticked ? (DownloadFormat.m4a, AudioQuality.high) : (DownloadFormat.original, AudioQuality.low),
      );
      await h.dispose(tester);
    });
  }

  testWidgets('the other device differs in one download key: the local other one completes the label', (tester) async {
    final h = await Harness.create(tester);
    // Here the default (m4a, high); there only the format differs.
    await open(tester, h, SyncPlan([], CollectionPlan(settings: const [SettingChange('downloadFormat', 'm4a', 'mp3Low')])),
        (_) {});
    expect(find.text('qui: M4A, lì: MP3 leggera'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('own device but only playlists arrive: a line explains it', (tester) async {
    final h = await Harness.create(tester);
    final only = planSync([], [_remote('u1', 'Road', 5, ['a'])], _resolve);
    await open(tester, h, only, (_) {});
    expect(find.textContaining('Arrivano solo le playlist'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    await open(tester, h, only, (_) {}, mine: false);
    expect(find.textContaining('Arrivano solo le playlist'), findsNothing);
    await h.dispose(tester);
  });

  Future<(Harness, List<SyncChoice?>)> openSettings(WidgetTester t, Map<String, Object> theirs) async {
    final h = await Harness.create(t);
    final results = <SyncChoice?>[];
    await h.pump(
      t,
      Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () async => results.add(
            await showSyncPreview(
              context,
              name: 'Pc',
              SyncPlan(
                const [],
                CollectionPlan(settings: planSettings(syncedSettings(ref.read(settingsProvider)), theirs)),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return (h, results);
  }

  testWidgets('the orders by screen are one row naming the screens, and hide the old pair', (t) async {
    final (h, _) = await openSettings(t, const {'librarySort': 'year', 'listSorts': '{"albums":"year:desc","artists":"recent:desc"}'});
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.text('Ordine degli elenchi'), findsOneWidget);
    expect(find.text('Album'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the old pair of a 1.9.x is one row and one tick', (t) async {
    final (h, results) = await openSettings(t, const {'librarySort': 'plays', 'librarySortAscending': true});
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.text('qui: Ascoltati di recente, Decrescente, lì: Più ascoltati, Crescente'), findsOneWidget);
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(results.single!.settings, {'librarySort', 'librarySortAscending'});
    await h.dispose(t);
  });

  testWidgets('download pairs that read as the same choice: no row, as with no settings', (t) async {
    // The default here is (m4a, high): (m4a, medium) reads «M4A» too.
    final (h, _) = await openSettings(t, {'downloadFormat': 'm4a', 'downloadQuality': 'medium'});
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.text('Impostazioni'), findsNothing);
    expect(find.text('Applica'), findsNothing);
    expect(find.text('Chiudi'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('tick then untick of the download row leaves nothing picked', (t) async {
    final (h, results) = await openSettings(t, {'downloadFormat': 'mp3High', 'downloadQuality': 'medium'});
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(results.single!.settings, isEmpty);
    await h.dispose(t);
  });

  testWidgets('one removed track counts in the button', (tester) async {
    final h = await Harness.create(tester);
    final one = planSync([_local('u1', 'Road', 10, [1, 2])], [_remote('u1', 'Road', 20, ['a'])], _resolve);
    await open(tester, h, one, (_) {});
    expect(find.text('Applica e rimuovi 1'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('songs and collections add up, named and in the error colour; closing applies nothing', (tester) async {
    final h = await Harness.create(tester, tracks: 3);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final ids = [for (final t in rows) t.id];
    final replaced = planSync([_local('u1', 'Road', 10, ids)], [_remote('u1', 'Road', 20, ['a'])], (_) => ids.first);
    final both = SyncPlan(replaced.entries, CollectionPlan(deletes: [tomb]));
    final results = <SyncChoice?>[];
    await open(tester, h, both, results.add);
    await pumpUntil(tester, () => find.textContaining('2 brani rimossi: ').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(find.text('2 brani usciranno da «Road» su questo dispositivo'), findsOneWidget);
    expect(find.text('Applica e rimuovi 3'), findsOneWidget);
    final line = tester.widget<Text>(find.textContaining('2 brani rimossi: '));
    final cc = tester.element(find.byType(SyncPreviewSheet)).cc;
    expect(line.style!.color, cc.danger);
    expect(line.data, contains(rows[1].title));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(SyncPreviewSheet), findsNothing);
    expect(results, [null]);
    await h.dispose(tester);
  });

  testWidgets('a double tap on «Applica» closes the sheet only', (tester) async {
    final h = await Harness.create(tester);
    final results = <SyncChoice?>[];
    await open(tester, h, planSync([], [_remote('u1', 'Road', 5, ['a'])], _resolve), results.add);
    final apply = tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!;
    apply();
    apply();
    await tester.pumpAndSettle();
    expect(results.single!.decision, SyncDecision.apply);
    expect(find.text('open'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('200 % text on a 360 dp phone: the buttons are reached by scrolling', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await open(tester, h, planSync([_local('u1', 'Road', 10, [1, 2])], [_remote('u1', 'Road', 20, ['a', 'x'])], _resolve), (_) {}, textScale: 2);
    // Not pinned: a pinned block this tall would cover the list.
    expect(find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(FilledButton)), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Annulla'), 100, scrollable: find.byType(Scrollable).last);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  SyncPlan removing({required bool missing, int playlists = 1}) => SyncPlan(
        [
          SyncEntry(
            action: SyncAction.add,
            remote: _remote('n', 'Nuova', 1, ['x']),
            missing: missing ? const [TrackRef(title: 'x')] : const [],
          ),
        ],
        CollectionPlan(deletes: [
          for (var i = 0; i < playlists; i++) TombstoneData(kind: TombstoneKind.playlist, key: 'u$i', deletedAt: 5),
        ]),
      );

  testWidgets('with removals every button that removes says so, in the danger colour', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: removing(missing: true, playlists: 2), name: 'Pc', canAsk: true)));
    final cc = tester.element(find.byType(SyncPreviewSheet)).cc;
    expect(find.text('Chiedi i brani mancanti'), findsNothing);
    final ask = tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Rimuovi 2 e chiedi i mancanti'));
    expect(ask.style!.foregroundColor!.resolve({}), cc.danger);
    expect(ask.style!.side!.resolve({})!.color, cc.danger);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).style!.backgroundColor!.resolve({}), cc.danger);
    await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: removing(missing: true, playlists: 0), name: 'Pc', canAsk: true)));
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Chiedi i brani mancanti')).style, isNull);
    await h.dispose(tester);
  });

  testWidgets('removed playlists are named, capped, in red and in the headline', (tester) async {
    final h = await Harness.create(tester);
    await tester.runAsync(() async {
      for (final (i, name) in const ['Estate', 'Inverno', 'Notte', 'Viaggio'].indexed) {
        await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(uuid: Value('u$i'), name: name, createdAt: 1, updatedAt: const Value(1)));
      }
    });
    await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: removing(missing: false, playlists: 4), name: 'Pc')));
    await pumpUntil(tester, () => find.textContaining('Estate').evaluate().isNotEmpty, reason: 'names');
    final red = tester.widget<Text>(find.textContaining('4 playlist rimosse: '));
    expect(red.data, endsWith('…'));
    expect('Estate Inverno Notte Viaggio'.split(' ').where(red.data!.contains).length, 3);
    expect(red.style!.color, tester.element(find.byType(SyncPreviewSheet)).cc.danger);
    expect(find.textContaining('4 playlist saranno rimosse da questo dispositivo: '), findsOneWidget);
    expect(find.textContaining('I file non vengono mai eliminati'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('two playlists lose songs: the headline names neither; names are capped', (tester) async {
    final h = await Harness.create(tester, tracks: 6);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final ids = [for (final t in rows) t.id];
    final plan = planSync(
      [_local('u1', 'Road', 10, ids), _local('u2', 'Gym', 10, ids)],
      [_remote('u1', 'Road', 20, ['a']), _remote('u2', 'Gym', 20, ['a'])],
      (_) => ids.first,
    );
    await h.pump(tester, Scaffold(body: SyncPreviewSheet(plan: plan, name: 'Pc')));
    await pumpUntil(tester, () => find.textContaining('5 brani rimossi: ').evaluate().isNotEmpty, reason: 'names');
    expect(find.text('10 brani usciranno dalle playlist di questo dispositivo'), findsOneWidget);
    expect(find.textContaining('uscirà da «'), findsNothing);
    expect(tester.widget<Text>(find.textContaining('5 brani rimossi: ').first).data, endsWith('…'));
    await h.dispose(tester);
  });
}
