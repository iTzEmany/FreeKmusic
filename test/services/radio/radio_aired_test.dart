import 'dart:io';

import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/services/radio/icy_title.dart';
import 'package:codecore/services/radio/radio_aired.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

const _station = RadioStation(id: 's1', name: 'Radio 105', streamUrl: 'https://radio.test/a');

void main() {
  test('splitting artist and title', () {
    IcySong? split(String s) => splitIcyTitle(s, 'Radio 105');
    expect(split('Queen - Radio Ga Ga'), (artist: 'Queen', title: 'Radio Ga Ga', doubtful: false));
    expect(split('Queen – Radio Ga Ga - RADIO 105'), (artist: 'Queen', title: 'Radio Ga Ga', doubtful: false));
    expect(split('A - B - C'), (artist: 'A', title: 'B - C', doubtful: true));
    expect(split('Il notiziario'), (artist: '', title: 'Il notiziario', doubtful: true));
    expect(split('QUEEN - RADIO GA GA')!.doubtful, isTrue);
    expect(split('BeyoncÃ© - Halo')!.doubtful, isTrue);
    expect(split('Jay-Z - Run This Town')!.artist, 'Jay-Z');
    for (final nothing in ['', ' - ', 'radio105', 'Pubblicità', 'Advertisement', 'www.radio105.it']) {
      expect(split(nothing), isNull, reason: nothing);
    }
  });

  test('saved newest first, repeats and adverts skipped, gone after 7 days, cleared', () async {
    final path = '${tempDir().path}/aired.json';
    var now = DateTime(2026, 12, 27, 12);
    RadioAiredStore open() => RadioAiredStore(() async => path, now: () => now);
    final store = open();
    final seen = <int>[];
    final sub = store.watch().listen((l) => seen.add(l.length));
    store.record(_station, 'Queen - Radio Ga Ga');
    store.record(_station, 'queen - radio ga ga');
    store.record(_station, 'Radio 105');
    store.record(_station, 'Pubblicità');
    now = now.add(const Duration(minutes: 4));
    store.record(_station, 'ABBA - SOS');
    expect([for (final s in await store.all()) s.title], ['SOS', 'Radio Ga Ga']);
    await Future<void>.value();
    await sub.cancel();
    expect(seen.last, 2);

    final again = open(); // read from disk
    expect((await again.all()).first.artist, 'ABBA');
    now = DateTime(2027, 1, 3, 12, 2);
    expect([for (final s in await again.all()) s.title], ['SOS']);
    await again.clear();
    expect(await open().all(), isEmpty);
    await store.close();
    await again.close();
  });

  test('a title that never changes shows when it was last heard', () async {
    final path = '${tempDir().path}/aired.json';
    var now = DateTime(2026, 12, 27, 12);
    final store = RadioAiredStore(() async => path, now: () => now);
    store.record(_station, 'ABBA - SOS');
    now = now.add(const Duration(hours: 3));
    store.record(_station, 'ABBA - SOS');
    final list = await store.all();
    expect(list.single.at, now);
    await store.close();
  });

  test('a broken file starts empty and is written again', () async {
    final path = '${tempDir().path}/aired.json';
    await File(path).writeAsString('{not json');
    final store = RadioAiredStore(() async => path, now: () => DateTime(2026, 12, 27));
    store.record(_station, 'ABBA - SOS');
    expect(await store.all(), hasLength(1));
    await store.close();
  });

  test('a slogan alternating with the song does not add it again; rows from the future expire', () async {
    final path = '${tempDir().path}/aired.json';
    var now = DateTime(2026, 12, 27, 12);
    RadioAiredStore open() => RadioAiredStore(() async => path, now: () => now);
    final store = open();
    for (var i = 0; i < 3; i++) {
      store.record(_station, 'ABBA - SOS');
      store.record(_station, 'La tua musica preferita');
      now = now.add(const Duration(seconds: 20));
    }
    expect(await store.all(), hasLength(2));
    // The clock was a month ahead, then set back.
    now = DateTime(2027, 1, 27);
    store.record(_station, 'Toto - Africa');
    await store.all();
    now = DateTime(2026, 12, 27, 13);
    expect([for (final s in await open().all()) s.title], isNot(contains('Africa')));
    await store.close();
  });

  test('an expired row does not block the same song', () async {
    var now = DateTime(2026, 12, 1, 12);
    final path = '${tempDir().path}/aired.json';
    final store = RadioAiredStore(() async => path, now: () => now);
    store.record(_station, 'ABBA - SOS');
    expect(await store.all(), hasLength(1));
    now = now.add(const Duration(days: 8));
    store.record(_station, 'ABBA - SOS');
    expect(await store.all(), hasLength(1));
    await store.close();
  });

  test('never more than $kAiredMax rows', () async {
    final path = '${tempDir().path}/aired.json';
    final at = DateTime(2026, 12, 1, 12).millisecondsSinceEpoch;
    await File(path).writeAsString(
      '[${[for (var i = 0; i <= kAiredMax; i++) '{"s":"s1","n":"R","w":$at,"a":"a","t":"$i"}'].join(',')}]',
    );
    final store = RadioAiredStore(() async => path, now: () => DateTime(2026, 12, 1, 13));
    expect(await store.all(), hasLength(kAiredMax));
    await store.close();
  });

  test('a missing side leaves no separator', () {
    for (final (raw, title) in [
      (' - Radio Ga Ga', 'Radio Ga Ga'),
      ('Queen - ', 'Queen'),
      ('- Radio Ga Ga', 'Radio Ga Ga'),
      (' | Notizie', 'Notizie'),
    ]) {
      expect(splitIcyTitle(cleanIcyTitle(raw, 'x'), 'x')?.title, title, reason: raw);
    }
  });
}
