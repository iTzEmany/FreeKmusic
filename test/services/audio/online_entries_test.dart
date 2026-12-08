import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:flutter_test/flutter_test.dart';

YtResult result(String id) => YtResult(
  id: id,
  title: 'Title $id',
  channel: 'Channel',
  duration: const Duration(minutes: 3, seconds: 20),
  artists: const ['A', 'B'],
  album: 'Album',
);

void main() {
  test('ids are negative and never reused, even after forget', () {
    final e = OnlineEntries();
    final a = e.register(result('a'));
    final b = e.register(result('b'));
    e.forget(b);
    final c = e.register(result('c'));
    expect({a, b, c}.length, 3);
    expect([a, b, c].every((i) => QueueId(i.value).isOnline), isTrue);
    expect(QueueId(5).isOnline, isFalse);
    expect(e[b], isNull);
    expect(e[a]!.result.id, 'a');
  });

  test('trackOf builds a synthetic track from the result', () {
    final e = OnlineEntries();
    final id = e.register(result('xyz'), seedTitle: 'Seed');
    final t = e.trackOf(id)!;
    expect(t.id, id);
    expect(t.path, 'online:youtube:xyz');
    expect(t.title, 'Title xyz');
    expect(t.artist, 'A, B');
    expect(t.album, 'Album');
    expect(t.durationMs, 200000);
    expect(t.kind, 0);
    expect(t.coverKey, isNull);
    expect(e[id]!.seedTitle, 'Seed');
  });

  test('trackOf of an unknown id is null', () {
    expect(OnlineEntries().trackOf(QueueId(-7)), isNull);
  });

  test(
    'rebindRow moves every entry bound to the merged row, and only those',
    () {
      final e = OnlineEntries();
      final a = e.register(result('a'));
      final b = e.register(result('b'));
      final c = e.register(result('c'));
      e.bindRow(a, 10);
      e.bindRow(b, 10);
      e.bindRow(c, 11);
      e.rebindRow(10, 20);
      expect([e[a]!.trackId, e[b]!.trackId, e[c]!.trackId], [20, 20, 11]);
    },
  );

  test('LAN entries share the negative id space and forget removes them', () {
    final e = OnlineEntries();
    final a = e.register(result('a'));
    final s = LanSource(uri: Uri.parse('http://192.168.1.5:8080/t/1'), title: 'T', artist: 'Ar', durationMs: 5000);
    final l1 = e.registerLan(s);
    final l2 = e.registerLan(s);
    expect({a, l1, l2}.length, 3);
    expect(QueueId(l1.value).isOnline, isTrue);
    expect(e.isLanId(l1), isTrue);
    expect(e.isLanId(a), isFalse);
    expect(e.lanOf(l1), same(s));
    final t = e.trackOf(l1)!;
    expect((t.path, t.format, t.title, t.artist, t.album, t.durationMs), ('lan:$l1', 'lan', 'T', 'Ar', '', 5000));
    e.forget(l1);
    expect(e.lanOf(l1), isNull);
    expect(e.trackOf(l1), isNull);
    expect(e.registerLan(s).value, lessThan(l2.value));
  });
}
