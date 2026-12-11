import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/pending_writes.dart';
import 'package:codecore/services/shuffle_plus/dislike_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import '../support/temp_dir.dart';

void main() {
  test('a scheduled store write is drained before the temp dir is deleted', () async {
    final dir = tempDir();
    final f = File(p.join(dir.path, 'dislikes.json'));
    final s = DislikeStore(file: () async => f, writeDelay: Duration.zero);
    await s.load();
    s.blockTrack(const DislikedTrack(videoId: 'v1', title: 't', artist: 'a'));
    await Future<void>.delayed(Duration.zero); // a zero-delay timer set earlier fires first
    await PendingWrites.drain();
    expect(PendingWrites.count, 0);
    expect(jsonDecode(f.readAsStringSync()), isNotNull);
  });
}
