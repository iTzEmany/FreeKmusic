import 'package:codecore/core/network_kind.dart';
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider, onlineEntriesProvider, queueProvider;
import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/stream_providers.dart';
import 'package:codecore/providers/offline_lookup_provider.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart' show QueueOfflineBanner;
import 'dart:io';
import 'package:codecore/services/audio/codecore_audio_handler.dart' show CodecoreAudioHandler;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/ui/widgets/online_queue_row.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

class _Handler implements CodecoreAudioHandler {
  _Handler(this.libraryIdOf);
  @override
  Future<int?> Function(YtResult)? libraryIdOf;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Net extends NetworkProbe {
  _Net(this.kind);
  NetworkKind kind;
  @override
  Future<NetworkKind> current() async => kind;
}

void main() {
  testWidgets('the offline banner counts the tracks still available', (tester) async {
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, const Scaffold(body: QueueOfflineBanner(count: 14, total: 20)));
    expect(find.text('Senza rete: 14 brani su 20 disponibili'), findsOneWidget);
    await h.dispose(tester);
  });

  test('offline, the streamed tracks missing from the cache are out; online, nothing', () async {
    final root = tempDir();
    final cache = StreamCache(Directory('${root.path}/c'), freeSpace: () async => null);
    await cache.open();
    final online = OnlineEntries();
    final hit = online.register(const YtResult(id: 'hit', title: 'Hit', channel: 'C', duration: null));
    final miss = online.register(const YtResult(id: 'miss', title: 'Miss', channel: 'C', duration: null));
    final dl = online.register(const YtResult(id: 'dl', title: 'Downloaded', channel: 'C', duration: null));
    await cache.put('youtube:hit', File('${root.path}/h.m4a.part')..writeAsBytesSync([1]));
    ProviderContainer make(bool up) => ProviderContainer(overrides: [
          networkProbeProvider.overrideWithValue(_Net(NetworkKind(online: up))),
          streamCacheProvider.overrideWithValue(cache),
          offlineStoreLookupProvider.overrideWithValue(null),
          onlineEntriesProvider.overrideWithValue(online),
          audioHandlerProvider.overrideWithValue(_Handler((r) async => r.id == 'dl' ? 7 : null)),
          queueProvider.overrideWith((ref) => Stream.value([online.trackOf(hit)!, online.trackOf(miss)!, online.trackOf(dl)!])),
        ]);
    final off = make(false);
    addTearDown(off.dispose);
    off.listen(networkOnlineProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await off.read(queueOfflineOutProvider.future), {miss});
    final on = make(true);
    addTearDown(on.dispose);
    on.listen(networkOnlineProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await on.read(queueOfflineOutProvider.future), isNull);
  });

  test('the network coming back without a change event clears the offline queue on reopen', () async {
    final net = _Net(const NetworkKind(online: false));
    final root = tempDir();
    final cache = StreamCache(Directory('${root.path}/c'), freeSpace: () async => null);
    await cache.open();
    final c = ProviderContainer(overrides: [
      streamCacheProvider.overrideWithValue(cache),
      offlineStoreLookupProvider.overrideWithValue(null),
      audioHandlerProvider.overrideWithValue(_Handler((r) async => null)),
      networkProbeProvider.overrideWithValue(net),
      onlineEntriesProvider.overrideWithValue(OnlineEntries()),
      queueProvider.overrideWith((ref) => Stream.value(<Track>[])),
    ]);
    addTearDown(c.dispose);
    final open = c.listen(queueOfflineOutProvider, (_, _) {});
    expect(await c.read(queueOfflineOutProvider.future), isEmpty);
    open.close(); // queue closed
    await Future<void>.delayed(Duration.zero); // autoDispose runs on the next tick
    net.kind = const NetworkKind(online: true); // no `changed` pushed
    c.listen(queueOfflineOutProvider, (_, _) {}); // queue reopened
    expect(await c.read(queueOfflineOutProvider.future), isNull);
  });

  testWidgets(
    'a streamed row says «Suggerito» and its menu has only the online actions',
    (tester) async {
      final h = await Harness.create(tester, tracks: 1);
      final online = OnlineEntries();
      final id = online.register(
        const YtResult(
          id: 'v1',
          title: 'Streamed',
          channel: 'Chan',
          duration: null,
          artists: ['Ann'],
        ),
        seedTitle: 'Seed',
        suggested: true,
      );
      await h.pump(
        tester,
        Scaffold(
          body: LiveTrackRow(
            track: online.trackOf(id)!,
            variant: TrackRowVariant.queue,
            onTap: () {},
          ),
        ),
        extraOverrides: [onlineEntriesProvider.overrideWithValue(online)],
      );
      expect(find.byType(OnlineQueueRow), findsOneWidget);
      expect(find.text('Suggerito'), findsOneWidget);
      expect(find.text('Streamed'), findsOneWidget);
      // One node «Suggerito, Ann»; the ', ' is not read on its own.
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('Suggerito, Ann')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^[, \n]+$')), findsNothing);
      handle.dispose();

      await tester.tap(find.byTooltip('Altre azioni').first);
      await tester.pumpAndSettle();
      expect(find.text('Aggiungi alla libreria'), findsOneWidget);
      expect(find.text('Aggiungi a playlist…'), findsOneWidget);
      expect(find.text('Non mi piace'), findsOneWidget);
      expect(find.text('Rimuovi dalla coda'), findsOneWidget);
      for (final library in [
        'Aggiungi ai preferiti',
        'Modifica…',
        'Elimina',
        'Aggiungi alla coda',
      ]) {
        expect(find.text(library), findsNothing, reason: library);
      }
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a searched online row has no «Suggerito» and no «Non mi piace»',
    (tester) async {
      final h = await Harness.create(tester, tracks: 1);
      final online = OnlineEntries();
      final id = online.register(
        const YtResult(
          id: 'v2',
          title: 'Searched',
          channel: 'Chan',
          duration: null,
          artists: ['Ann'],
        ),
      );
      await h.pump(
        tester,
        Scaffold(
          body: LiveTrackRow(
            track: online.trackOf(id)!,
            variant: TrackRowVariant.queue,
            onTap: () {},
          ),
        ),
        extraOverrides: [onlineEntriesProvider.overrideWithValue(online)],
      );
      expect(find.text('Searched'), findsOneWidget);
      expect(find.text('Suggerito'), findsNothing);
      expect(find.text('Ann'), findsOneWidget);
      expect(find.text(', '), findsNothing);
      await tester.tap(find.byTooltip('Altre azioni').first);
      await tester.pumpAndSettle();
      expect(find.text('Aggiungi alla libreria'), findsOneWidget);
      expect(find.text('Non mi piace'), findsNothing);
      await h.dispose(tester);
    },
  );

  testWidgets('a library row has no «Suggerito» marker', (tester) async {
    final h = await Harness.create(tester, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single;
    await h.pump(
      tester,
      Scaffold(
        body: LiveTrackRow(
          track: track,
          variant: TrackRowVariant.queue,
          onTap: () {},
        ),
      ),
    );
    expect(find.byType(OnlineQueueRow), findsNothing);
    expect(find.text('Suggerito'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the «in libreria» check shows on a queue row only when asked', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 1);
    final track = (await h.db.select(h.db.tracks).get()).single;
    for (final on in [false, true]) {
      await h.pump(
        tester,
        Scaffold(
          body: LiveTrackRow(
            track: track,
            variant: TrackRowVariant.queue,
            inLibrary: on,
            onTap: () {},
          ),
        ),
      );
      expect(
        find.byIcon(Icons.check_circle_rounded),
        on ? findsOneWidget : findsNothing,
      );
      if (on) {
        expect(
          tester
              .widget<Icon>(find.byIcon(Icons.check_circle_rounded))
              .semanticLabel,
          'Già in libreria',
        );
      }
    }
    await h.dispose(tester);
  });

  testWidgets('the reorder handle of a streamed row is 48x48, grabbable at its edge', (tester) async {
    final h = await Harness.create(tester, tracks: 1);
    final online = OnlineEntries();
    final id = online.register(const YtResult(id: 'v3', title: 'Dragged', channel: 'Chan', duration: null));
    var started = -1;
    await h.pump(
      tester,
      Scaffold(
        body: ReorderableListView(
          buildDefaultDragHandles: false,
          onReorderStart: (i) => started = i,
          onReorderItem: (_, _) {},
          children: [
            OnlineQueueRow(key: const ValueKey(0), track: online.trackOf(id)!, onTap: () {}, reorderIndex: 0),
          ],
        ),
      ),
      extraOverrides: [onlineEntriesProvider.overrideWithValue(online)],
    );
    final grip = find.byType(ReorderableDragStartListener);
    expect(tester.getSize(grip), const Size(48, 48));
    final g = await tester.startGesture(tester.getTopLeft(grip) + const Offset(2, 2));
    await tester.pump(const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 100));
    expect(started, 0);
    await g.up();
    await tester.pumpAndSettle();
    await h.dispose(tester);
  });
}
