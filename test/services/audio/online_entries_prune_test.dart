import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:flutter_test/flutter_test.dart';

YtResult result(String id) => YtResult(id: id, title: 'T$id', channel: 'C', duration: const Duration(minutes: 3));

void main() {
  late DateTime clock;
  late OnlineEntries e;
  var kept = <int>{};

  setUp(() {
    clock = DateTime(2026, 1, 1);
    kept = {};
    e = OnlineEntries(now: () => clock, maxEntries: 5, maxAge: const Duration(hours: 1), grace: const Duration(minutes: 1))
      ..keep = () => kept;
  });

  void later(Duration d) => clock = clock.add(d);

  test('over the bound the oldest unreferenced entries go, the queued and the current ones stay', () {
    final ids = [for (var i = 0; i < 5; i++) e.register(result('$i'))];
    later(const Duration(minutes: 5));
    kept = {ids[0].value, ids[1].value}; // queued / playing
    final fresh = [for (var i = 5; i < 9; i++) e.register(result('$i'))];
    expect(e[ids[0]], isNotNull);
    expect(e[ids[1]], isNotNull);
    expect(e[ids[2]], isNull);
    expect(e[ids[4]], isNull);
    expect(fresh.every((i) => e[i] != null), isTrue);
    expect(e.idsOf(result('3')), isEmpty);
  });

  test('the bound holds after every register, and only the surplus goes, the oldest first', () {
    final ids = <int>[];
    for (var i = 0; i < 40; i++) {
      later(const Duration(minutes: 2));
      ids.add(e.register(result('$i')).value);
      final alive = [for (var k = 0; k <= i; k++) ...e.idsOf(result('$k'))];
      expect(alive.length, lessThanOrEqualTo(5), reason: 'after register $i');
      expect(alive.length, i < 4 ? i + 1 : 5, reason: 'only the surplus goes, after register $i');
    }
    final alive = [for (var k = 0; k < 40; k++) ...e.idsOf(result('$k'))];
    expect(alive.map((i) => i.value).toList(), ids.sublist(35)); // the oldest went first
  });

  test('a forgotten id no longer counts toward the bound', () {
    final ids = [for (var i = 0; i < 5; i++) e.register(result('$i'))];
    for (final id in ids.take(3)) {
      e.forget(id);
    }
    later(const Duration(minutes: 5));
    final x = e.register(result('x'));
    expect(ids.skip(3).every((i) => e[i] != null), isTrue, reason: 'under the bound nothing else goes');
    expect(e[x], isNotNull);
  });

  test('a station registered again gets the grace, so a list of an old and a new station survives', () {
    const old = RadioStation(id: 'old', name: 'O', streamUrl: 'http://o');
    const fresh = RadioStation(id: 'new', name: 'N', streamUrl: 'http://n');
    final a = e.registerRadio(old);
    later(const Duration(hours: 2));
    expect(e.registerRadio(old), a);
    final b = e.registerRadio(fresh);
    expect(e.isRadioId(a), isTrue);
    expect(e.isRadioId(b), isTrue);
  });

  test('a keep that throws does not make register throw, and nothing is pruned that time', () {
    final old = e.register(result('old'));
    later(const Duration(hours: 2));
    e.keep = () => throw StateError('boom');
    expect(() => e.register(result('n')), returnsNormally);
    expect(e[old], isNotNull);
  });

  test('keep is not asked while under the bound and nothing is old', () {
    var asked = 0;
    e.keep = () {
      asked++;
      return {};
    };
    e.register(result('a'));
    e.register(result('b'));
    expect(asked, 0);
  });

  test('what is younger than the grace is never pruned, even over the bound', () {
    final ids = [for (var i = 0; i < 8; i++) e.register(result('$i'))];
    expect(ids.every((i) => e[i] != null), isTrue);
  });

  test('entries older than maxAge go even under the bound, unless in use', () {
    final old = e.register(result('old'));
    final used = e.register(result('used'));
    kept = {used.value};
    later(const Duration(hours: 2));
    e.register(result('new'));
    expect(e[old], isNull);
    expect(e[used], isNotNull);
  });

  test('radio stations and LAN sources are pruned too, and a pruned station gets a new id', () {
    const station = RadioStation(id: 's', name: 'S', streamUrl: 'http://x');
    final r = e.registerRadio(station);
    final l = e.registerLan(LanSource(uri: Uri.parse('http://h/a'), title: 'a'));
    later(const Duration(hours: 2));
    e.register(result('x'));
    expect(e.isRadioId(r), isFalse);
    expect(e.isLanId(l), isFalse);
    expect(e.registerRadio(station), isNot(r));
  });

  test('without a keep function nothing is pruned', () {
    final bare = OnlineEntries(now: () => clock, maxEntries: 1, maxAge: const Duration(minutes: 1));
    final a = bare.register(result('a'));
    later(const Duration(hours: 5));
    bare.register(result('b'));
    expect(bare[a], isNotNull);
  });
}
