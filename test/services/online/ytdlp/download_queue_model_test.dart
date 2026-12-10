import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/net/retry_policy.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:flutter_test/flutter_test.dart';

bool live(DownloadStatus s) => s == DownloadStatus.queued || s == DownloadStatus.downloading || s == DownloadStatus.waitingRetry;
bool term(DownloadStatus s) => s == DownloadStatus.done || s == DownloadStatus.failed || s == DownloadStatus.cancelled;
const legal = {
  DownloadStatus.queued: {DownloadStatus.downloading, DownloadStatus.cancelled},
  DownloadStatus.downloading: {DownloadStatus.done, DownloadStatus.failed, DownloadStatus.cancelled, DownloadStatus.waitingRetry},
  DownloadStatus.waitingRetry: {DownloadStatus.queued, DownloadStatus.cancelled, DownloadStatus.downloading},
};

Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  // Seeded model test: random operations against the queue's invariants (the indexes must agree with a scan).
  for (final seed in [11, 22, 33, 44, 55]) {
    test('random ops vs invariants, seed $seed', () async {
      final rnd = Random(seed);
      var emits = 0;
      final pend = <String, Completer<String>>{};
      final waits = <Completer<void>>[];
      final settled = <int, int>{};
      late DownloadQueue q;
      q = DownloadQueue(
        maxParallel: 2,
        downloader: (res, dir, cancel) async* {
          final c = Completer<String>();
          pend[res.title] = c;
          final o = await Future.any([c.future, cancel.whenCancel.then((_) => 'cancel')]);
          pend.remove(res.title);
          if (o == 'net') throw const YtException(YtErrorKind.network, 'x');
          if (o == 'fatal') throw const YtException(YtErrorKind.unavailable, 'x');
          if (o == 'ok') yield DownloadProgress(received: 1, total: 1, path: '/o/${res.title}');
          if (o == 'cancel') {
            final k = res.title.hashCode % 3;
            if (k == 0) yield DownloadProgress(received: 1, total: 1, path: '/o/${res.title}');
            if (k == 1) throw const YtException(YtErrorKind.network, 'late');
          }
        },
        outDir: () async => Directory.systemTemp,
        onChanged: (_) => emits++,
        onSettled: (i) => settled[i.id] = (settled[i.id] ?? 0) + 1,
        retryPolicy: RetryPolicy(jitter: 0),
        wait: (_) {
          final c = Completer<void>();
          waits.add(c);
          return c.future;
        },
      );
      var n = 0;
      final cancelledDown = <int>{};
      final mustCancel = <int>[];
      var maxPar = 2;
      Map<int, DownloadItem> snap() => {for (final e in q.items) e.id: e};
      var before = snap();
      for (var step = 0; step < 2000; step++) {
        final op = rnd.nextInt(100);
        String desc;
        if (op < 25) {
          final id = 'k${rnd.nextInt(4)}';
          q.add(YtResult(id: id, title: 'T${n++}', channel: 'c', duration: null), tag: 'g$n');
          desc = 'add $id';
        } else if (op < 45) {
          final ds = pend.keys.toList();
          if (ds.isEmpty) continue;
          final t = ds[rnd.nextInt(ds.length)];
          final o = ['ok', 'ok', 'net', 'net', 'fatal'][rnd.nextInt(5)];
          pend[t]!.complete(o);
          desc = 'finish $t $o';
        } else if (op < 55) {
          final ids = before.keys.toList();
          if (ids.isEmpty) continue;
          final id = ids[rnd.nextInt(ids.length)];
          final st = before[id]!.status;
          if (st == DownloadStatus.downloading) cancelledDown.add(id);
          if (st == DownloadStatus.queued || st == DownloadStatus.waitingRetry) mustCancel.add(id);
          q.cancel(id);
          desc = 'cancel $id';
        } else if (op < 65) {
          if (waits.isEmpty) continue;
          final c = waits.removeAt(rnd.nextInt(waits.length));
          c.complete();
          desc = 'fire wait';
        } else if (op < 80) {
          final key = 'youtube:k${rnd.nextInt(4)}';
          DownloadItem? exp;
          for (final e in before.values) {
            if (e.result.indexKey == key && live(e.status)) {
              exp = e;
              break;
            }
          }
          String? seen;
          var called = false;
          final tagNew = rnd.nextBool() ? 'm${n++}' : null;
          final emitsBefore = emits;
          final r = q.mergeTag(key, (t) {
            called = true;
            seen = t;
            return tagNew;
          });
          expect(called, exp != null, reason: 'step $step mergeTag($key) live-existence');
          if (exp != null) expect(seen, exp.tag, reason: 'step $step mergeTag picked the wrong item');
          expect(r, exp != null && tagNew != null, reason: 'step $step');
          if (r) {
            expect(emits, greaterThan(emitsBefore), reason: 'step $step mergeTag did not emit');
            final after = snap()[exp!.id]!;
            expect(after.tag, tagNew);
            expect(after.status, exp.status);
          }
          desc = 'merge $key';
        } else if (op < 85) {
          final ck = 'k${rnd.nextInt(4)}';
          final coin = rnd.nextInt(3) > 0;
          for (final e in before.values) {
            if (e.result.id == ck && coin) {
              if (e.status == DownloadStatus.downloading) cancelledDown.add(e.id);
              if (e.status == DownloadStatus.queued || e.status == DownloadStatus.waitingRetry) mustCancel.add(e.id);
            }
          }
          q.cancelWhere((e) => e.result.id == ck && coin);
          desc = 'cancelWhere';
        } else if (op < 90) {
          q.clearFinished();
          expect(q.items.where((e) => term(e.status)), isEmpty, reason: 'step $step: clearFinished left finished items');
          desc = 'clearFinished';
        } else if (op < 95) {
          final want = 1 + rnd.nextInt(8);
          maxPar = want.clamp(1, 3);
          q.maxParallel = want;
          desc = 'maxPar $maxPar';
        } else {
          // probe all keys: hidden index must agree with a scan
          desc = 'probe';
        }
        await settle();
        final now = snap();
        for (final id in mustCancel) {
          expect(now[id]!.status, DownloadStatus.cancelled, reason: 'step $step ($desc): cancel of a $id that was queued/waiting did not cancel it');
        }
        mustCancel.clear();
        for (final id in cancelledDown) {
          final stt = now[id]?.status;
          if (stt != null) expect(stt == DownloadStatus.cancelled || stt == DownloadStatus.failed, isTrue, reason: 'step $step ($desc): item $id cancelled while downloading ended $stt');
        }
        // legal transitions
        for (final e in now.values) {
          final o = before[e.id];
          if (o != null && o.status != e.status) {
            expect(legal[o.status]?.contains(e.status) ?? false, isTrue, reason: 'step $step ($desc): ${o.status} -> ${e.status} of ${e.id}');
          }
        }
        for (final o in before.values) {
          if (!now.containsKey(o.id)) expect(term(o.status), isTrue, reason: 'step $step ($desc): live item ${o.id} vanished');
        }
        final down = now.values.where((e) => e.status == DownloadStatus.downloading).toList();
        final queued = now.values.where((e) => e.status == DownloadStatus.queued).toList();
        final started = down.where((e) => before[e.id]?.status != DownloadStatus.downloading).toList();
        final cont = down.length - started.length;
        if (started.isNotEmpty) expect(cont + started.length <= maxPar || cont >= maxPar, isTrue, reason: 'step $step: over parallel');
        if (queued.isNotEmpty) expect(down.length >= maxPar, isTrue, reason: 'step $step ($desc): idle slot with queued work');
        for (final s in started) {
          for (final qq in queued) {
            expect(s.id < qq.id, isTrue, reason: 'step $step ($desc): started ${s.id} before queued ${qq.id} (retry lost its place?)');
          }
        }
        // settled exactly once per terminal item, never for live
        for (final e in now.values) {
          expect(settled[e.id] ?? 0, term(e.status) ? 1 : 0, reason: 'step $step ($desc): settle count of ${e.id} ${e.status}');
        }
        // hidden index probe
        for (var k = 0; k < 4; k++) {
          final key = 'youtube:k$k';
          final exp = now.values.where((e) => e.result.indexKey == key && live(e.status)).toList();
          String? seen;
          var called = false;
          q.mergeTag(key, (t) {
            called = true;
            seen = t;
            return null;
          });
          expect(called, exp.isNotEmpty, reason: 'step $step ($desc): probe $key');
          expect(q.hasLive(key), exp.isNotEmpty, reason: 'step $step ($desc): hasLive $key');
          if (exp.isNotEmpty) expect(seen, exp.first.tag, reason: 'step $step ($desc): probe first $key');
        }
        before = now;
      }
      q.dispose();
      expect(q.items.where((e) => e.status == DownloadStatus.queued || e.status == DownloadStatus.waitingRetry), isEmpty, reason: 'dispose left queued/waiting items');
    });
  }
}
