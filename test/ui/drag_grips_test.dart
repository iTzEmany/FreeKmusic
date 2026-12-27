// 270.17: a finger that waits on the grip still drags, in every reorderable list of songs.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_queue_sheet.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/widgets/online_queue_row.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Holds the first grip well past the long press, then drags it [dy] down.
Future<void> _waitAndDrag(WidgetTester tester, {double dy = 150}) async {
  final g = await tester.startGesture(tester.getCenter(find.byIcon(Icons.drag_handle_rounded).first));
  await tester.pump(kLongPressTimeout * 2);
  for (var i = 0; i < 5; i++) {
    await g.moveBy(Offset(0, dy / 5));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await g.up();
  await _settle(tester);
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _FakeJam extends JamController {
  final sent = <JamCommand>[];

  @override
  JamUiState build() => const JamUiState(
        phase: JamPhase.active,
        role: JamRole.host,
        jam: JamState(
          version: 1,
          mode: JamMode.host,
          items: [
            JamItem(id: 1, ownerDeviceId: 'host', title: 'Prima', ext: 'mp3', durationMs: 1000),
            JamItem(id: 2, ownerDeviceId: 'host', title: 'Seconda', ext: 'mp3', durationMs: 1000),
            JamItem(id: 3, ownerDeviceId: 'host', title: 'Terza', ext: 'mp3', durationMs: 1000),
          ],
          currentIndex: 0,
          hostDeviceId: 'host',
          outputDeviceId: 'host',
        ),
      );

  @override
  Future<JamError?> send(JamCommand cmd) async {
    sent.add(cmd);
    return null;
  }
}

void main() {
  testWidgets('queue row', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 5);
    final ids = [for (final t in (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!) t.id];
    await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController())));
    await _settle(tester);
    await _waitAndDrag(tester);
    expect(find.byType(BottomSheet), findsNothing);
    expect(h.handler.queueIds.indexOf(QueueId(ids[1])), greaterThan(1));
    await h.dispose(tester);
  });

  testWidgets('online queue row', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final moves = <(int, int)>[];
    await h.pump(
      tester,
      Scaffold(
        body: ReorderableListView.builder(
          buildDefaultDragHandles: false,
          itemCount: tracks.length,
          onReorderItem: (a, b) => moves.add((a, b)),
          itemBuilder: (_, i) => SizedBox(
            key: ValueKey(i),
            height: 64,
            child: OnlineQueueRow(track: tracks[i], onTap: () {}, reorderIndex: i),
          ),
        ),
      ),
    );
    await _settle(tester);
    await _waitAndDrag(tester);
    expect(moves, hasLength(1));
    expect(moves.single.$1, 0);
    await h.dispose(tester);
  });

  testWidgets('playlist row, while editing the order', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester, tracks: 3);
    final repo = PlaylistRepository(h.db);
    final playlist = (await tester.runAsync(() async {
      final ids = [for (final Track t in await h.db.select(h.db.tracks).get()) t.id];
      final id = await repo.create('Mix');
      await repo.addTracks(id, ids);
      return (await h.db.select(h.db.playlists).get()).singleWhere((p) => p.id == id);
    }))!;
    await h.pump(tester, PlaylistDetailScreen(playlist: playlist));
    await _settle(tester);
    await tester.tap(find.byTooltip('Altre azioni').first);
    await _settle(tester);
    await tester.tap(find.text('Modifica ordine'));
    await _settle(tester);
    Future<List<String?>> order() async =>
        (await tester.runAsync(() async => [for (final t in await repo.watchTracks(playlist.id).first) t.title as String?]))!;
    final before = await order();
    await _waitAndDrag(tester);
    expect(await order(), isNot(before));
    await h.dispose(tester);
  });

  testWidgets('Jam row', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final jam = _FakeJam();
    await h.pump(
      tester,
      const Scaffold(body: CustomScrollView(slivers: [JamQueueSliver()])),
      extraOverrides: [jamProvider.overrideWith(() => jam)],
    );
    await _settle(tester);
    await _waitAndDrag(tester);
    expect(jam.sent, hasLength(1));
    await h.dispose(tester);
  });
}
