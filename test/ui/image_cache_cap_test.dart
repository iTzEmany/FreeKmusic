import 'package:codecore/services/memory/image_cache_cap.dart';
import 'package:flutter/painting.dart' show ImageCache;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('desktop: capped without reading the RAM', () async {
    final cache = ImageCache();
    await applyImageCacheCap(cache, android: false, readMeminfo: () async => fail('not read'));
    expect(cache.maximumSizeBytes, 64 << 20);
    expect(cache.maximumSize, kImageCacheMaxCount);
  });

  test('android: 48 MB with 4 GB, 64 MB above, 64 MB when unreadable', () async {
    Future<int> cap(Future<String> Function() r) async {
      final cache = ImageCache();
      await applyImageCacheCap(cache, android: true, readMeminfo: r);
      expect(cache.maximumSize, kImageCacheMaxCount);
      return cache.maximumSizeBytes;
    }

    expect(await cap(() async => 'MemTotal:  3900000 kB\n'), 48 << 20);
    expect(await cap(() async => 'MemTotal:  7900000 kB\n'), 64 << 20);
    expect(await cap(() async => 'nothing'), 64 << 20);
  });
}
