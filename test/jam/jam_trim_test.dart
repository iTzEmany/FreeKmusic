import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/jam_output.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Map<String, Object?> msg([Map<String, Object?> extra = const {}]) =>
    {'id': 1, 'owner': 'me', 'title': 'A', 'ext': 'mp3', ...extra};

JamState state(JamItem i) => JamState(
      version: 1,
      items: [i],
      currentIndex: 0,
      playing: false,
      positionMs: 0,
      positionAt: 0,
      hostDeviceId: 'host',
      outputDeviceId: 'me',
    );

void main() {
  test('tolerant read: boundaries 0 and equal points, and points past a day are the whole track', () {
    expect(JamItem.tryParse(msg({'trimStartMs': 0, 'trimEndMs': 9000}))!.trimStartMs, 0);
    expect(JamItem.tryParse(msg({'trimStartMs': 0}))!.trimEndMs, isNull);
    expect(JamItem.tryParse(msg({'trimEndMs': 0}))!.trimEndMs, isNull, reason: 'an end at 0 is no end');
    expect(JamItem.tryParse(msg({'trimStartMs': 1000, 'trimEndMs': 1001}))!.trimEndMs, 1001);
    expect(JamItem.tryParse(msg({'trimStartMs': 1000, 'trimEndMs': 1000}))!.trimStartMs, isNull);
    final day = 24 * 3600 * 1000;
    expect(JamItem.tryParse(msg({'trimStartMs': day, 'trimEndMs': day + 5000}))!.trimStartMs, day);
    expect(JamItem.tryParse(msg({'trimStartMs': day, 'trimEndMs': day + 5000}))!.trimEndMs, isNull);
    expect(JamItem.tryParse(msg({'trimStartMs': 9000000000000000000}))!.trimStartMs, isNull);
  });

  test('trim round trips and is omitted when absent (R-398)', () {
    const i = JamItem(id: 1, ownerDeviceId: 'me', title: 'A', ext: 'mp3', trimStartMs: 1000, trimEndMs: 9000);
    final back = JamItem.tryParse(i.toJson())!;
    expect(back.clip, const Clip(startMs: 1000, endMs: 9000));
    expect(i.copyWith(id: 2).clip, i.clip);
    const plain = JamItem(id: 1, ownerDeviceId: 'me', title: 'A', ext: 'mp3');
    expect(plain.toJson().keys, isNot(contains('trimStartMs')));
    expect(plain.toJson().keys, isNot(contains('trimEndMs')));
  });

  test('a message without the fields, or with garbage, is the whole track', () {
    expect(JamItem.tryParse(msg())!.clip, isNull);
    for (final bad in <Map<String, Object?>>[
      {'trimStartMs': 'x', 'trimEndMs': 1.5},
      {'trimStartMs': -5, 'trimEndMs': null},
      {'trimStartMs': 9000, 'trimEndMs': 1000},
    ]) {
      expect(JamItem.tryParse(msg(bad))!.clip, isNull, reason: '$bad');
    }
    expect(JamItem.tryParse(msg({'trimStartMs': 2000}))!.clip, const Clip(startMs: 2000));
  });

  for (final remote in [false, true]) {
    test('the output loads the clip from a ${remote ? 'remote' : 'local'} source', () async {
      final backend = FakeBackend();
      final out = JamOutput(
        deviceId: 'me',
        backend: backend,
        resolve: (_) async =>
            remote ? JamSource.remote(Uri.parse('http://10.0.0.2:1/f'), const {}) : const JamSource.local('/m/a.mp3'),
      );
      await out.apply(state(JamItem.tryParse(msg({'trimStartMs': 1000, 'trimEndMs': 9000}))!));
      expect(remote ? backend.loadUriClips : backend.loadClips, [const Clip(startMs: 1000, endMs: 9000)]);
      await out.dispose();
    });
  }
}
