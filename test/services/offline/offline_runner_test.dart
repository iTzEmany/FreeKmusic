import 'dart:async';
import 'dart:io';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/services/offline/offline_plan.dart';
import 'package:codecore/services/offline/offline_runner.dart';
import 'package:codecore/services/offline/offline_store.dart';
import 'package:codecore/services/online/retry_policy.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/services/shuffle_plus/radio_gate.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const k1 = 'youtube:aaaaaaaaaaa', k2 = 'youtube:bbbbbbbbbbb';

void main() {
  late AppDatabase db;
  late Directory tmp, root;
  late OfflineStore store;
  late RadioGate gate;
  var net = const NetworkKind();
  var userBusy = false;
  var opts = const DownloadOptions();
  final seen = <DownloadOptions>[];
  final todo = <String>[];
  Object? failWith;
  var calls = 0;
  late CancelToken tok;
  Future<void> Function()? inNext;
  OfflineStore? useStore;

  YtResult res(String k) => YtResult(id: k.split(':').last, title: k, channel: 'c', duration: Duration.zero);

  OfflineRunner make({Stream<DownloadProgress> Function(YtResult, Directory, DownloadOptions)? dl}) => OfflineRunner(
    store: useStore ?? store,
    root: () async => root,
    download: (r, dir, cancel, o) {
      tok = cancel;
      seen.add(o);
      calls++;
      if (dl != null) return dl(r, dir, o);
      return () async* {
        if (failWith != null) throw failWith!;
        dir.createSync(recursive: true);
        final f = File(p.join(dir.path, '${r.id}.m4a'))..writeAsBytesSync([1, 2, 3]);
        yield DownloadProgress(path: f.path);
      }();
    },
    next: (skip) async {
      await inNext?.call();
      for (final k in todo) {
        if (skip.contains(k) || await store.fileFor(k) != null) continue;
        return (candidate: OfflineCandidate(streamKey: k, estBytes: 3, source: 0), result: res(k));
      }
      return null;
    },
    network: () async => net,
    userBusy: () => userBusy,
    active: () => true,
    options: () => opts,
    gate: gate,
    retry: RetryPolicy(delays: const [Duration.zero, Duration.zero], jitter: 0),
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('offr');
    root = Directory(p.join(tmp.path, 'offline'));
    store = OfflineStore(OfflineRepository(db), () async => root);
    gate = RadioGate();
    net = const NetworkKind();
    userBusy = false;
    opts = const DownloadOptions();
    seen.clear();
    todo
      ..clear()
      ..addAll([k1, k2]);
    failWith = null;
    calls = 0;
    inNext = null;
    useStore = null;
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  test('unmetered: downloads every file, one at a time, no leftovers in offline/', () async {
    await make().poke();
    expect(await store.fileFor(k1), isNotNull);
    expect(await store.fileFor(k2), isNotNull);
    expect(root.listSync().length, 2);
  });

  test('metered: nothing; back on Wi-Fi: resumed (R-331)', () async {
    net = const NetworkKind(metered: true);
    final r = make();
    await r.poke();
    expect(calls, 0);
    net = const NetworkKind();
    await r.poke();
    expect(await store.fileFor(k2), isNotNull);
  });

  test('metered + forced («Scarica ora»): started (R-332); the force lasts one run', () async {
    net = const NetworkKind(metered: true);
    final r = make();
    await r.poke(force: true);
    expect(calls, 2);
    todo.add('youtube:ccccccccccc');
    await r.poke();
    expect(calls, 2);
  });

  test('offline network: nothing', () async {
    net = const NetworkKind(online: false);
    await make().poke();
    expect(calls, 0);
  });

  test('options come from the settings (R-338)', () async {
    opts = const DownloadOptions(format: DownloadFormat.mp3High, rateLimitKBps: 50);
    await make().poke();
    expect(seen.first.format, DownloadFormat.mp3High);
    expect(seen.first.rateLimitKBps, 50);
  });

  test('429: pause shared, run stops; user download busy: not started (R117)', () async {
    failWith = const YtException(YtErrorKind.rateLimited);
    await make().poke();
    expect(calls, 1);
    expect(gate.rateLimited, isTrue);
    failWith = null;
    await make().poke();
    expect(calls, 1); // still paused
    gate.pausedUntil = null;
    userBusy = true;
    await make().poke();
    expect(calls, 1);
    userBusy = false;
    await make().poke();
    expect(calls, 3);
  });

  test('transient error retried; permanent error skipped and the run goes on', () async {
    failWith = const YtException(YtErrorKind.network);
    final r = make();
    await r.poke();
    expect(calls, 6); // 3 attempts per file, both given up
    expect(await store.fileFor(k1), isNull);
  });

  test('network turns metered mid-download: the download is cancelled and nothing is stored', () async {
    final gateOpen = Completer<void>();
    late OfflineRunner r;
    r = make(
      dl: (res, dir, o) async* {
        gateOpen.complete();
        await Completer<void>().future.timeout(const Duration(milliseconds: 300), onTimeout: () {});
        if (tok.isCancelled) throw StateError('cancelled');
        dir.createSync(recursive: true);
        yield DownloadProgress(path: (File(p.join(dir.path, 'x.m4a'))..writeAsBytesSync([1])).path);
      },
    );
    final run = r.poke();
    await gateOpen.future;
    net = const NetworkKind(metered: true);
    await r.poke();
    await run;
    expect(await store.fileFor(k1), isNull);
    expect(root.listSync().where((e) => e.path.endsWith('.part')), isEmpty);
  });

  test('halt() cancels the download in flight and waits for the run; nothing is stored', () async {
    final started = Completer<void>();
    final r = make(
      dl: (res, dir, o) async* {
        started.complete();
        await Completer<void>().future.timeout(const Duration(milliseconds: 300), onTimeout: () {});
        if (tok.isCancelled) throw StateError('cancelled');
      },
    );
    final run = r.poke();
    await started.future;
    await r.halt();
    await run;
    expect(r.running, isFalse);
    expect(await store.fileFor(k1), isNull);
  });

  test('a poke while next() runs stops the run before the download (metered, user busy)', () async {
    final r = make();
    inNext = () async {
      net = const NetworkKind(metered: true);
      unawaited(r.poke());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      inNext = null;
    };
    await r.poke();
    expect(calls, 0, reason: 'a download started on a metered network');
    net = const NetworkKind();
    inNext = () async {
      userBusy = true;
      unawaited(r.poke());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      inNext = null;
    };
    await r.poke();
    expect(calls, 0, reason: 'a download started while the user downloads');
  });

  test('the network turning metered during the retry backoff stops the run', () async {
    final r = make(
      dl: (rr, dir, o) {
        net = const NetworkKind(metered: true);
        return Stream.error(const YtException(YtErrorKind.network));
      },
    );
    await r.poke();
    expect(calls, 1);
  });

  test('a poke in the last turn of the loop gets one more pass', () async {
    var nexts = 0;
    todo.clear();
    final r = make();
    inNext = () async {
      if (nexts++ == 0) unawaited(r.poke());
    };
    await r.poke();
    expect(nexts, 2);
  });

  test('a failed key is tried again once the network comes back', () async {
    failWith = const YtException(YtErrorKind.network);
    final r = make();
    await r.poke();
    final c1 = calls;
    failWith = null;
    await r.poke();
    expect(calls, c1, reason: 'not before the network changed');
    net = const NetworkKind(online: false);
    await r.poke();
    net = const NetworkKind();
    await r.poke();
    expect(calls, greaterThan(c1));
    expect(await store.fileFor(k1), isNotNull);
  });

  test('a failing put leaves no .part behind, and a sweep at start/Svuota reclaims a dead download', () async {
    useStore = _FailPut(OfflineRepository(db), () async => root);
    await make().poke();
    expect(root.listSync(), isEmpty, reason: 'the .part of the failed put');
    final dead = File(p.join(root.path, 'youtube_ddddddddddd.m4a.part'))..writeAsBytesSync([1]);
    await store.reconcile({}, atStart: true);
    expect(dead.existsSync(), isFalse);
  });

  test('a leftover that cannot be deleted does not end the run: the next key is tried; ', () async {
    var n = 0;
    final r = make(dl: (res, dir, o) {
      if (n++ == 0) {
        dir.createSync(recursive: true);
        Process.runSync('chmod', ['500', root.path]);
        throw StateError('boom');
      }
      Process.runSync('chmod', ['700', root.path]);
      return () async* {
        dir.createSync(recursive: true);
        yield DownloadProgress(path: (File(p.join(dir.path, '${res.id}.m4a'))..writeAsBytesSync([1])).path);
      }();
    });
    await r.poke();
    Process.runSync('chmod', ['700', root.path]);
    expect(n, 2);
    expect(await store.fileFor(k2), isNotNull);
  }, skip: Platform.isWindows ? 'chmod does not make a folder read-only on Windows' : false);
}


class _FailPut extends OfflineStore {
  _FailPut(super.repo, super.root);
  @override
  Future<void> put(String streamKey, File part, {required int source}) => throw const FileSystemException('disk full');
}
