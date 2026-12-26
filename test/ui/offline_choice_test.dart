// One «Offline» for a playlist: «Per sempre» / «Gestiti da soli» (D-862, F-1011, F-1012).
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/keep_offline_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  ProviderContainer cont(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<Playlist> streamPlaylist(WidgetTester tester, Harness h) async => (await tester.runAsync(() async {
    final repo = PlaylistRepository(h.db);
    final id = await repo.create('Notte');
    await repo.addTracks(id, [1, 2]);
    await h.db.update(h.db.tracks).write(const TracksCompanion(kind: Value(2), saved: Value(true)));
    return (h.db.select(h.db.playlists)..where((t) => t.id.equals(id))).getSingle();
  }))!;

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Offline'));
    await tester.pumpAndSettle();
  }

  testWidgets('automatic on: header «Offline» + «Gestiti da soli» = 2 taps, writes p:<uuid>; no old entries', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final pl = await streamPlaylist(tester, h);
    await h.pump(tester, PlaylistDetailScreen(playlist: pl));
    await settle(tester);
    cont(tester).read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true));
    expect(find.byTooltip('Scarica'), findsNothing);
    expect(find.text('Tieni offline'), findsNothing);
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    expect(find.text('Offline'), findsNothing, reason: 'the menu no longer has its own «Offline»');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await open(tester);
    await tester.tap(find.text('Gestiti da soli'));
    await tester.pumpAndSettle();
    expect(cont(tester).read(settingsProvider).offlinePlaylists, ['p:${pl.uuid}']);
    expect(find.text('Accendere «Scarica da solo i brani delle liste»?'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('automatic off: «Gestiti da soli» asks to turn it on (+1 tap); «Accendi» writes the existing key', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final pl = await streamPlaylist(tester, h);
    await h.pump(tester, PlaylistDetailScreen(playlist: pl));
    await settle(tester);
    await open(tester);
    await tester.tap(find.text('Gestiti da soli'));
    await tester.pumpAndSettle();
    expect(find.text('Accendere «Scarica da solo i brani delle liste»?'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(cont(tester).read(settingsProvider).offlineAuto, isFalse);
    expect(cont(tester).read(settingsProvider).offlinePlaylists, isEmpty);
    await open(tester);
    await tester.tap(find.text('Gestiti da soli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accendi'));
    await tester.pumpAndSettle();
    expect(cont(tester).read(settingsProvider).offlineAuto, isTrue);
    expect(cont(tester).read(settingsProvider).offlinePlaylists, ['p:${pl.uuid}']);
    await h.dispose(tester);
  });

  testWidgets('«Per sempre» downloads for real and removes the managed mark; «Non tenere offline» removes it too', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final pl = await streamPlaylist(tester, h);
    final got = <int>[];
    await h.pump(tester, PlaylistDetailScreen(playlist: pl), extraOverrides: [
      keepOfflineProvider.overrideWithValue((tracks) async {
        got.addAll([for (final t in tracks) t.id]);
        return 2;
      }),
    ]);
    await settle(tester);
    cont(tester).read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true, offlinePlaylists: ['p:${pl.uuid}', 's:9']));
    await tester.pump();
    await open(tester);
    await tester.tap(find.text('Per sempre'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(got, hasLength(2));
    expect(cont(tester).read(settingsProvider).offlinePlaylists, ['s:9'], reason: 'only this playlist loses its mark');
    cont(tester).read(settingsProvider.notifier).update((s) => s.copyWith(offlinePlaylists: ['p:${pl.uuid}']));
    await tester.pump();
    await open(tester);
    await tester.tap(find.text('Non tenere offline'));
    await tester.pumpAndSettle();
    expect(cont(tester).read(settingsProvider).offlinePlaylists, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('«Per sempre» with a declined metered confirm keeps the managed mark (R3)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final pl = await streamPlaylist(tester, h);
    var downloaded = 0;
    await h.pump(tester, PlaylistDetailScreen(playlist: pl), extraOverrides: [
      keepOfflineMeteredAskProvider.overrideWithValue((tracks) async => (count: 2, mb: 8)),
      keepOfflineProvider.overrideWithValue((tracks) async => ++downloaded),
    ]);
    await settle(tester);
    cont(tester).read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true, offlinePlaylists: ['p:${pl.uuid}']));
    await tester.pump();
    await open(tester);
    await tester.tap(find.text('Per sempre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(downloaded, 0);
    expect(cont(tester).read(settingsProvider).offlinePlaylists, ['p:${pl.uuid}'], reason: 'nothing was downloaded: the copies stay managed');
    await h.dispose(tester);
  });

  testWidgets('smart playlist: the same sheet writes s:<id>', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    await tester.runAsync(() => h.db.update(h.db.tracks).write(const TracksCompanion(kind: Value(2), saved: Value(true))));
    final id = (await tester.runAsync(
      () => SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Uno', rules: 'album:"Album 1"'),
    ))!;
    await h.pump(tester, SmartPlaylistScreen(id: id));
    await settle(tester);
    cont(tester).read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true));
    await open(tester);
    await tester.tap(find.text('Gestiti da soli'));
    await tester.pumpAndSettle();
    expect(cont(tester).read(settingsProvider).offlinePlaylists, ['s:$id']);
    await h.dispose(tester);
  });
}
