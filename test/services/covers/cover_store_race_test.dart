import 'dart:typed_data';

import 'package:codecore/services/covers/cover_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

/// Parallel tracks of one album (and the two stores the app holds on one
/// folder) save the same cover at once.
void main() {
  final bytes = List.filled(CoverStore.thumbMinBytes, 7);
  final key = CoverStore.coverKeyFor('album');

  for (final overwrite in [false, true]) {
    test('concurrent saves of one key all get it (overwrite: $overwrite)', () async {
      final dir = tempDir();
      final a = CoverStore(dir), b = CoverStore(dir);
      if (overwrite) await a.saveFromBytes('album', bytes, 'image/jpeg');
      final keys = await Future.wait([
        for (var i = 0; i < 16; i++)
          (i.isEven ? a : b).saveFromBytes('album', bytes, 'image/jpeg', overwrite: overwrite),
      ]);
      expect(keys, everyElement(key));
      expect(dir.listSync().map((e) => p.basename(e.path)), ['$key.jpg']);
    });
  }

  test('concurrent thumbnails of one cover, two stores', () async {
    final dir = tempDir();
    await CoverStore(dir).saveFromBytes('album', bytes, 'image/jpeg');
    var made = 0;
    Future<Uint8List?> encode(Uint8List _) async {
      made++;
      return Uint8List.fromList([1, 2, 3]);
    }

    final a = CoverStore(dir, thumbnails: encode), b = CoverStore(dir, thumbnails: encode);
    final wrote = await Future.wait([for (var i = 0; i < 16; i++) (i.isEven ? a : b).ensureThumb(key)]);
    expect(wrote.where((w) => w), hasLength(1));
    expect(made, 1);
  });
}
