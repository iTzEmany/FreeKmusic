import 'dart:async';
import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/net/retry_policy.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/wait_until.dart';

YtResult r(String id) => YtResult(id: id, title: 'Song', channel: 'Band', duration: null);

void main() {
  test('a retried item keeps its arrival place in the line', () async {
    final started = <String>[];
    final bGate = Completer<void>();
    final retryGate = Completer<void>();
    var aTries = 0;
    final q = DownloadQueue(
      downloader: (res, dir, cancel) async* {
        started.add(res.id);
        if (res.id == 'a' && aTries++ == 0) {
          throw const YtException(YtErrorKind.network, 'x');
        }
        if (res.id == 'b') await bGate.future;
        yield DownloadProgress(received: 1, total: 1, path: '/o/${res.id}');
      },
      outDir: () async => Directory.systemTemp,
      onChanged: (_) {},
      retryPolicy: RetryPolicy(),
      wait: (_) => retryGate.future,
    );
    q.add(r('a'));
    q.add(r('b'));
    q.add(r('c'));
    await waitUntil(() => started.contains('b'));
    retryGate.complete();
    await waitUntil(() => q.items.first.status == DownloadStatus.queued);
    bGate.complete();
    await waitUntil(() => q.items.every((e) => e.status == DownloadStatus.done));
    expect(started, ['a', 'b', 'a', 'c']);
    q.dispose();
  });

  test('mergeTag takes the first live item of the key and skips finished ones', () async {
    final gate = Completer<void>();
    final q = DownloadQueue(
      downloader: (res, dir, cancel) async* {
        await gate.future;
        yield DownloadProgress(received: 1, total: 1, path: '/o/${res.id}');
      },
      outDir: () async => Directory.systemTemp,
      onChanged: (_) {},
    );
    q.add(r('a'), tag: 't1');
    q.add(r('a'), tag: 't2');
    final key = r('a').indexKey;
    expect(q.mergeTag(key, (t) => '$t+'), isTrue);
    expect(q.items.map((e) => e.tag), ['t1+', 't2']);
    q.cancel(q.items.first.id);
    gate.complete();
    await waitUntil(() => q.items.last.status == DownloadStatus.done);
    expect(q.mergeTag(key, (t) => '$t+'), isFalse); // none is live any more
    expect(q.mergeTag('nope', (t) => t), isFalse);
    q.dispose();
  });

  test('a 5000 item import finds items by index, not by scanning', () async {
    const n = 5000;
    _Counting.keyReads = 0;
    final q = DownloadQueue(
      downloader: (res, dir, cancel) async* {
        await cancel.whenCancel;
      },
      outDir: () async => Directory.systemTemp,
      onChanged: (_) {},
    );
    final sw = Stopwatch()..start();
    for (var i = 0; i < n; i++) {
      final res = _Counting('v$i');
      q.add(res);
      q.mergeTag(res.indexKey, (t) => 'row$i');
    }
    for (final e in q.items.reversed) {
      q.cancel(e.id);
    }
    sw.stop();
    // A scan per merge read the key of every live item (about n*n/2 reads); an index reads a few per item.
    expect(_Counting.keyReads, lessThan(n * 20));
    expect(sw.elapsedMilliseconds, lessThan(10000)); // wide: only a runaway fails it
    await waitUntil(() => q.items.every((e) => e.status == DownloadStatus.cancelled));
    expect(q.items.first.tag, 'row0');
    q.dispose();
  });
}

/// Counts how often the queue reads the index key of its items.
class _Counting extends YtResult {
  _Counting(String id) : super(id: id, title: 'Song', channel: 'Band', duration: null);
  static int keyReads = 0;

  @override
  String get indexKey {
    keyReads++;
    return super.indexKey;
  }
}
