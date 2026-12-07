import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/pending_writes.dart';
import 'package:codecore/services/shuffle_plus/dislike_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('a scheduled store write is drained before the temp dir is deleted', () async {
    final dir = Directory.systemTemp.createTempSync('pw');
    final f = File(p.join(dir.path, 'dislikes.json'));
    final s = DislikeStore(file: () async => f, writeDelay: Duration.zero);
    await s.load();
    s.blockTrack(const DislikedTrack(videoId: 'v1', title: 't', artist: 'a'));
    await Future<void>.delayed(const Duration(milliseconds: 5)); // let the zero-delay timer fire
    await PendingWrites.drain();
    expect(PendingWrites.count, 0);
    expect(jsonDecode(f.readAsStringSync()), isNotNull);
    dir.deleteSync(recursive: true);
  });
}
