import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/spectrum/spectrum_cache.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:codecore/services/spectrum/spectrum_service.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/spectrum_support.dart';

/// Disk-free cache: real file I/O never completes under [fakeAsync].
class _Cache implements SpectrumCache {
  final stored = <int, SpectrumData>{};
  var reads = 0;
  var full = false;

  /// A read of one of these ids ends when its completer does.
  final slow = <int, Completer<void>>{};

  @override
  Future<SpectrumData?> get(int id, SpectrumStamp stamp) async {
    reads++;
    await slow[id]?.future;
    return stored[id];
  }

  @override
  Future<int> put(int id, SpectrumStamp stamp, SpectrumData data) async {
    if (full) return 0;
    stored[id] = data;
    return data.frames.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rig {
  final cache = _Cache();
  final started = <String>[];
  final _open = <String, Completer<SpectrumData>>{};
  var on = true;
  late final service = SpectrumService(
    analyze: (path) {
      started.add(path);
      return (_open[path] = Completer()).future;
    },
    cache: cache,
    enabled: () => on,
    stampOf: (_) async => (size: 1, mtimeMs: 1),
  );

  final results = <int, SpectrumData?>{};

  void ask(Track t) => unawaited(service.request(t).then((v) => results[t.id] = v));

  void finish(int id) => _open['/m/$id.mp3']!.complete(spectrumSample);
}

void main() {
  void run(void Function(FakeAsync async, _Rig rig) body) => fakeAsync((async) {
    final rig = _Rig();
    body(async, rig);
  });

  test('one analysis at a time, and only the last track waits', () {
    run((async, rig) {
      for (final id in [1, 2, 3]) {
        rig.ask(spectrumTrack(id));
        async.flushMicrotasks();
      }
      expect(rig.started, ['/m/1.mp3']);
      expect(rig.results, {2: null});
      rig.finish(1);
      async.flushMicrotasks();
      expect(rig.started, ['/m/1.mp3', '/m/3.mp3']);
      expect(rig.results[1], isNotNull);
      rig.finish(3);
      async.flushMicrotasks();
      expect(rig.results[3], isNotNull);
      expect(rig.cache.stored.keys, [1, 3]);
    });
  });

  test('back to the running track drops the waiting one and shares the analysis', () {
    run((async, rig) {
      for (final id in [1, 2, 1]) {
        rig.ask(spectrumTrack(id));
        async.flushMicrotasks();
      }
      rig.finish(1);
      async.flushMicrotasks();
      expect(rig.started, ['/m/1.mp3']);
      expect(rig.results[1], isNotNull);
      expect(rig.results[2], isNull);
    });
  });

  test('nothing starts in the background; the last track starts on resume', () {
    run((async, rig) {
      rig.service.setForeground(false);
      rig.ask(spectrumTrack(1));
      rig.ask(spectrumTrack(2));
      async.elapse(const Duration(hours: 1));
      expect(rig.started, isEmpty);
      rig.service.setForeground(true);
      async.flushMicrotasks();
      expect(rig.started, ['/m/2.mp3']);
    });
  });

  test('streams, Opus, WebM, episodes and tracks over 30 minutes never start', () {
    run((async, rig) {
      for (final t in [
        spectrumTrack(1, kind: 2),
        spectrumTrack(-1),
        spectrumTrack(2, path: '/m/2.opus'),
        spectrumTrack(3, path: '/m/3.WEBM'),
        spectrumTrack(4, kind: 1),
        spectrumTrack(5, durationMs: 30 * 60 * 1000 + 1),
      ]) {
        rig.ask(t);
      }
      async.flushMicrotasks();
      expect(rig.started, isEmpty);
      expect(rig.cache.reads, 0);
    });
  });

  test('switch off: no file read or written, no analysis, no timer', () {
    run((async, rig) {
      rig.on = false;
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      expect(rig.started, isEmpty);
      expect((rig.cache.reads, rig.cache.stored.length, async.pendingTimers.length), (0, 0, 0));
    });
  });

  test('switched off during an analysis: nothing saved, the queue is not stuck', () {
    run((async, rig) {
      rig.ask(spectrumTrack(1));
      rig.ask(spectrumTrack(2));
      async.flushMicrotasks();
      rig.on = false;
      rig.service.stopWaiting();
      rig.finish(rig.started.single == '/m/1.mp3' ? 1 : 2);
      async.flushMicrotasks();
      expect(rig.cache.stored, isEmpty);
      rig.on = true;
      rig.ask(spectrumTrack(3));
      async.flushMicrotasks();
      expect(rig.started.last, '/m/3.mp3');
    });
  });

  test('a failed track is logged and not tried again; the next one runs', () {
    final logged = <String>[];
    final old = debugPrint;
    debugPrint = (message, {wrapWidth}) => logged.add(message ?? '');
    addTearDown(() => debugPrint = old);
    run((async, rig) {
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      rig._open['/m/1.mp3']!.completeError(const FileSystemException('broken'));
      async.flushMicrotasks();
      expect(rig.results, {1: null});
      expect(logged.join(), contains('track 1 not analyzed'));
      rig.results.clear();
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      expect(rig.started, ['/m/1.mp3']);
      expect(rig.results, {1: null});
      rig.ask(spectrumTrack(2));
      async.flushMicrotasks();
      expect(rig.started, ['/m/1.mp3', '/m/2.mp3']);
    });
  });

  test('a late cache read of an older track does not replace the newer one that waits', () {
    run((async, rig) {
      rig.ask(spectrumTrack(3));
      async.flushMicrotasks();
      final read = rig.cache.slow[1] = Completer<void>();
      rig.ask(spectrumTrack(1));
      rig.ask(spectrumTrack(2));
      async.flushMicrotasks();
      read.complete();
      async.flushMicrotasks();
      rig.finish(3);
      async.flushMicrotasks();
      expect(rig.started, ['/m/3.mp3', '/m/2.mp3']);
    });
  });

  test('an analysis that could not be saved is kept for the session', () {
    run((async, rig) {
      rig.cache.full = true;
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      rig.finish(1);
      async.flushMicrotasks();
      rig.results.clear();
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      expect(rig.started, ['/m/1.mp3']);
      expect(rig.results[1], isNotNull);
    });
  });

  test('a cached track starts nothing', () {
    run((async, rig) {
      rig.cache.stored[1] = SpectrumData(bands: 1, fps: 1, durationMs: 1000, frames: Uint8List(1));
      rig.ask(spectrumTrack(1));
      async.flushMicrotasks();
      expect(rig.started, isEmpty);
      expect(rig.results[1], isNotNull);
    });
  });
}
