import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/spectrum/spectrum_cache.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

final _data = SpectrumData(bands: 24, fps: 10, durationMs: 1000, frames: Uint8List(240));
const _stamp = (size: 10, mtimeMs: 20);

void main() {
  late Directory dir;
  var clock = DateTime(2026, 1, 1, 12);
  setUp(() => dir = tempDir());

  SpectrumCache cache({int cap = spectrumCacheCapBytes, Future<Set<int>> Function()? liveIds}) => SpectrumCache(
    dir: () async => dir,
    liveIds: liveIds,
    capBytes: cap,
    now: () => clock = clock.add(const Duration(minutes: 1)),
  );

  List<String> names() => [for (final f in dir.listSync()) p.basename(f.path)]..sort();

  test('stored analyses are read back; another size or time means recompute', () async {
    final c = cache();
    expect(await c.put(1, _stamp, _data), 251);
    expect((await c.get(1, _stamp))!.frameCount, 10);
    expect(await c.get(1, (size: 11, mtimeMs: 20)), isNull);
    expect(await c.get(1, (size: 10, mtimeMs: 21)), isNull);
    await c.put(1, (size: 11, mtimeMs: 20), _data);
    expect(names(), ['1-11-20.bin'], reason: 'the stale one is removed');
  });

  test('a truncated file or an unknown version means recompute', () async {
    final f = File(p.join(dir.path, '1-10-20.bin'))..writeAsBytesSync(encodeSpectrum(_data).sublist(0, 100));
    expect(await cache().get(1, _stamp), isNull);
    f.writeAsBytesSync(encodeSpectrum(_data)..[4] = 9);
    expect(await cache().get(1, _stamp), isNull);
  });

  test('over the cap the least recently used goes first', () async {
    final c = cache(cap: 251 * 2);
    await c.put(1, _stamp, _data);
    await c.put(2, _stamp, _data);
    await c.get(1, _stamp); // 2 is now the oldest
    await c.put(3, _stamp, _data);
    expect(names(), ['1-10-20.bin', '3-10-20.bin']);
  });

  test('the first save creates the folder', () async {
    final c = SpectrumCache(dir: () async => Directory(p.join(dir.path, 'spectra')));
    expect(await c.put(1, _stamp, _data), 251);
    expect((await c.get(1, _stamp))!.frameCount, 10);
  });

  test('a time of last use that cannot be set loses nothing', () async {
    // The clock stands for the failing setLastModified: both are inside the touch.
    final c = SpectrumCache(dir: () async => dir, now: () => throw const FileSystemException('read-only'));
    expect(await c.put(1, _stamp, _data), 251);
    expect((await c.get(1, _stamp))!.frameCount, 10);
  });

  test('the first use removes tracks no longer in the library and cut-short writes', () async {
    for (final n in ['1-10-20.bin', '2-10-20.bin', '3-10-20.bin.tmp']) {
      File(p.join(dir.path, n)).writeAsBytesSync(encodeSpectrum(_data));
    }
    await cache(liveIds: () async => {1}).get(1, _stamp);
    expect(names(), ['1-10-20.bin']);
  });

  test('an empty library is not trusted', () async {
    File(p.join(dir.path, '2-10-20.bin')).writeAsBytesSync(encodeSpectrum(_data));
    await cache(liveIds: () async => {}).get(1, _stamp);
    expect(names(), ['2-10-20.bin']);
  });
}
