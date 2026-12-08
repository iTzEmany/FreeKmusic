import 'dart:math';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/load_state.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/player_state.dart';
import 'package:codecore/services/audio/queue_editor.dart';
import 'package:flutter_test/flutter_test.dart';

YtResult result(String id) => YtResult(id: id, title: 'T$id', channel: 'C', duration: const Duration(minutes: 3));

void main() {
  late DateTime clock;
  late OnlineEntries online;
  late PlayQueue q;
  late PlayerState ps;
  late LoadState ls;
  late QueueEditor ed;
  late List<bool> loads; // play flag of each loadCurrent
  late int refreshes, changes;

  setUp(() {
    clock = DateTime(2026, 1, 1);
    online = OnlineEntries(now: () => clock, maxEntries: 5, maxAge: const Duration(hours: 1), grace: const Duration(minutes: 1));
    q = PlayQueue(random: Random(1));
    ps = PlayerState();
    ls = LoadState();
    loads = [];
    refreshes = changes = 0;
    ed = QueueEditor(
      queue: q,
      ls: ls,
      ps: ps,
      online: () => online,
      queueChanged: () => changes++,
      refreshWindow: () async => refreshes++,
      loadCurrent: ({required bool play}) async => loads.add(play),
      trackChanged: (_) {},
    );
    online.keep = () => ed.inUse;
  });

  void later(Duration d) => clock = clock.add(d);

  group('undo pins what the registry would prune', () {
    test('«Svuota» then «Annulla» after the registry pruned', () {
      final a = online.register(result('a')), b = online.register(result('b'));
      q.setItems([7, a.value, b.value], startIndex: 0);
      final before = ed.clearUpcoming();
      later(const Duration(hours: 2));
      online.register(result('new')); // any registration prunes
      ed.restoreQueue(before!);
      expect(q.items, contains(a.value));
      expect(online[a], isNotNull);
      expect(online[b], isNotNull);
    });

    test('a removal then its undo after the registry pruned', () {
      final a = online.register(result('a')), b = online.register(result('b'));
      q.setItems([7, a.value, b.value], startIndex: 0);
      later(const Duration(hours: 2));
      ed.removeQueueId(a);
      online.register(result('new'));
      ed.putBackInQueue(1, a, user: false);
      expect(online[a], isNotNull);
    });

    test('removeFromQueue pins the removed entry too', () {
      final a = online.register(result('a'));
      q.setItems([7, a.value], startIndex: 0);
      later(const Duration(hours: 2));
      ed.removeFromQueue(1);
      online.register(result('new'));
      expect(online[a], isNotNull);
    });

    test('a refused undo, or a new list, lets the pins go', () {
      final a = online.register(result('a'));
      q.setItems([7, a.value], startIndex: 0);
      final before = ed.clearUpcoming()!;
      q.setItems([9], startIndex: 0); // another track plays: the undo is refused
      ed.restoreQueue(before);
      later(const Duration(hours: 2));
      online.register(result('new'));
      expect(online[a], isNull);

      final b = online.register(result('b'));
      q.setItems([7, b.value], startIndex: 0);
      ed.clearUpcoming();
      ed.forgetUndo(); // what a new list does
      later(const Duration(hours: 2));
      online.register(result('n2'));
      expect(online[b], isNull);
    });
  });

  group('edits', () {
    test('removing the playing entry loads the next one, keeping play/pause', () async {
      q.setItems([1, 2, 3], startIndex: 0);
      ps.backend = BackendState.playing;
      await ed.removeFromQueue(0);
      expect(loads, [true]);
      expect(q.currentId, 2);
      ps.backend = BackendState.paused;
      await ed.removeQueueId(const QueueId(2));
      expect(loads, [true, false]);
    });

    test('removing another entry only refreshes the window', () async {
      q.setItems([1, 2, 3], startIndex: 0);
      await ed.removeFromQueue(2);
      await ed.removeQueueId(const QueueId(2));
      expect(loads, isEmpty);
      expect(refreshes, 2);
    });

    test('removeTracks forgets the shadow row and clears the source when the queue empties', () async {
      q.setItems([1, 2], startIndex: 0);
      ps.source = [1, 2];
      ls.shadowId = 2;
      await ed.removeTracks({2});
      expect(ls.shadowId, isNull);
      expect(ps.source, [1]);
      expect(loads, isEmpty);
      await ed.removeTracks({1});
      expect(q.isEmpty, isTrue);
      expect(ps.source, isNull);
      expect(loads, isEmpty); // no current track in the state: nothing to reload
    });

    test('removeTracks with nothing in the queue changes nothing', () async {
      q.setItems([1], startIndex: 0);
      final n = changes;
      await ed.removeTracks({5});
      expect(changes, n);
    });

    test('nextInQueue tells the lists when a shuffled lap restarts', () {
      q.setItems([1, 2, 3], startIndex: 0);
      q.shuffle = true;
      q.repeat = PlayRepeat.all;
      ed.nextInQueue();
      ed.nextInQueue();
      final n = changes;
      ed.nextInQueue(); // past the last: a new lap
      expect(changes, n + 1);
    });
  });
}
