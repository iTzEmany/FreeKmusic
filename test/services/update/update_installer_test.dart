import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/online/net/update_checker.dart';
import 'package:codecore/services/update/update_installer.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sodium/sodium_sumo.dart';
import 'package:codecore/core/app_info.dart' show kUpdatePublicKey;
import 'package:codecore/services/update/update_signature.dart' show verifyUpdateSignature;

import '../../support/temp_dir.dart';

/// The real file, except that [held] makes a delete fail as Windows does on an open file.
class _HeldFile implements File {
  _HeldFile(this.f, this.held);
  final File f;
  final bool Function() held;

  @override
  String get path => f.path;
  @override
  Future<bool> exists() => f.exists();
  @override
  bool existsSync() => f.existsSync();
  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      held() ? Future.error(FileSystemException('held open', path, const OSError('sharing violation', 32))) : f.delete();
  @override
  void createSync({bool recursive = false, bool exclusive = false}) => f.createSync(recursive: recursive, exclusive: exclusive);
  @override
  RandomAccessFile openSync({FileMode mode = FileMode.read}) => f.openSync(mode: mode);
  @override
  Future<Uint8List> readAsBytes() => f.readAsBytes();
  @override
  Future<File> rename(String newPath) => f.rename(newPath);
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  final body = List<int>.generate(200000, (i) => i % 251);
  late HttpServer server;
  late Directory tmp;
  late UpdateInstaller installer;
  var cutShort = false;
  late Uint8List pub;
  late Uint8List goodSig;
  var sigBody = <int>[];
  var hits = <String>[];
  void Function()? onSigRequest;

  setUpAll(() async {
    final sodium = await SodiumSumoInit.init();
    final kp = sodium.crypto.sign.keyPair();
    pub = kp.publicKey;
    goodSig = sodium.crypto.sign.detached(message: Uint8List.fromList(body), secretKey: kp.secretKey);
  });

  setUp(() async {
    cutShort = false;
    hits = [];
    onSigRequest = null;
    sigBody = goodSig;
    tmp = tempDir('upd');
    installer = UpdateInstaller(dir: () async => Directory('${tmp.path}/updates'), publicKey: pub);
    server = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      hits.add(r.uri.path);
      if (r.uri.path.endsWith('.sig')) {
        onSigRequest?.call();
        r.response.add(sigBody);
        await r.response.close();
        return;
      }
      if (cutShort) {
        final s = await r.response.detachSocket(writeHeaders: false);
        s.add('HTTP/1.1 200 OK\r\ncontent-length: ${body.length}\r\n\r\n'.codeUnits + body.sublist(0, 1000));
        await s.flush();
        s.destroy();
        return;
      }
      r.response.contentLength = body.length;
      r.response.add(body);
      await r.response.close();
    });
  });

  UpdateAsset asset(String? sha) => UpdateAsset(
    name: 'a.apk',
    url: Uri.parse('http://127.0.0.1:${server.port}/a.apk'),
    size: body.length,
    sha256: sha,
  );

  test('right digest: the last event carries the file', () async {
    final events = await installer.download(asset(sha256.convert(body).toString()), CancelToken()).toList();
    expect(events.last.file!.lengthSync(), body.length);
    expect(events.length, greaterThan(1));
  });

  test('wrong digest: error and no file', () async {
    final s = installer.download(asset('00' * 32), CancelToken());
    await expectLater(s, emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.corrupt))));
    expect(File('${tmp.path}/updates/a.apk').existsSync(), isFalse);
  });

  test('connection cut short: interrupted, and it can be tried again', () async {
    cutShort = true;
    final sha = sha256.convert(body).toString();
    await expectLater(
      installer.download(asset(sha), CancelToken()),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.interrupted))),
    );
    cutShort = false;
    expect((await installer.download(asset(sha), CancelToken()).toList()).last.file, isNotNull);
  });

  test('cancel: cancelled and no file', () async {
    final token = CancelToken()..cancel();
    await expectLater(
      installer.download(asset(sha256.convert(body).toString()), token),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.cancelled))),
    );
    expect(File('${tmp.path}/updates/a.apk').existsSync(), isFalse);
  });

  test('cancelled while downloading: cancelled and no file', () async {
    final token = CancelToken();
    final s = installer.download(asset(sha256.convert(body).toString()), token);
    await expectLater(
      s.map((e) {
        token.cancel();
        return e;
      }),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.cancelled))),
    );
    expect(File('${tmp.path}/updates/a.apk').existsSync(), isFalse);
  });

  test('updatesDir: the cache folder in the Flatpak sandbox, the temporary one otherwise', () async {
    Future<Directory> t() async => Directory('/t');
    Future<Directory> c() async => Directory('/c');
    expect((await updatesDir(env: {'FLATPAK_ID': 'x'}, tmp: t, cache: c)).path, p.join('/c', 'updates'));
    expect((await updatesDir(env: {'FLATPAK_ID': ''}, tmp: t, cache: c, linux: false)).path, p.join('/t', 'updates'));
    expect((await updatesDir(env: {}, tmp: t, cache: c, linux: false)).path, p.join('/t', 'updates'));
  });

  test('clearUpdatesDir empties the folder', () async {
    final d = Directory('${tmp.path}/updates')..createSync();
    File('${d.path}/x').writeAsStringSync('1');
    await clearUpdatesDir(() async => d);
    expect(d.existsSync(), isFalse);
  });

  test('no digest: corrupt and no file', () async {
    await expectLater(
      installer.download(asset(null), CancelToken()),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.corrupt))),
    );
    expect(File('${tmp.path}/updates/a.apk').existsSync(), isFalse);
  });

  test('digest with spaces and capitals still matches', () async {
    final sha = ' ${sha256.convert(body).toString().toUpperCase()} ';
    expect((await installer.download(asset(sha), CancelToken()).toList()).last.file, isNotNull);
  });

  test('a name with ../ stays inside the updates folder', () async {
    final a = UpdateAsset(
      name: '../evil.apk',
      url: Uri.parse('http://127.0.0.1:${server.port}/a.apk'),
      size: body.length,
      sha256: sha256.convert(body).toString(),
    );
    await installer.download(a, CancelToken()).toList();
    expect(File('${tmp.path}/updates/evil.apk').existsSync(), isTrue);
    expect(File('${tmp.path}/evil.apk').existsSync(), isFalse);
  });

  test('clearUpdatesDir on a missing folder does not throw', () async {
    await clearUpdatesDir(() async => Directory('${tmp.path}/none'));
  });

  group('signed (Windows installer, AppImage)', () {
    UpdateAsset sigAsset() =>
        UpdateAsset(name: 'a.apk.sig', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk.sig'), size: 64);
    Stream<UpdateProgress> run({UpdateAsset? sig, String? sha}) =>
        installer.download(asset(sha ?? sha256.convert(body).toString()), CancelToken(), sig: sig, signed: true);
    Matcher bad() => emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.badSignature)));
    List<String> left() => Directory('${tmp.path}/updates').listSync().map((e) => p.basename(e.path)).toList();

    test('valid signature: the file is renamed from .part and nothing else is left', () async {
      final events = await run(sig: sigAsset()).toList();
      expect(p.normalize(events.last.file!.path), p.join(tmp.path, 'updates', 'a.apk')); // Windows mixes / and \
      expect(events.where((e) => e.file != null), hasLength(1));
      expect(left(), ['a.apk']);
    });

    test('a signature that is not valid: refused, no file, no .part', () async {
      sigBody = Uint8List.fromList(goodSig)..[3] ^= 1;
      await expectLater(run(sig: sigAsset()), bad());
      expect(left(), isEmpty);
    });

    test('signature by another key: refused', () async {
      final other = UpdateInstaller(dir: () async => Directory('${tmp.path}/updates'), publicKey: Uint8List(32));
      await expectLater(other.download(asset(sha256.convert(body).toString()), CancelToken(), sig: sigAsset(), signed: true), bad());
      expect(left(), isEmpty);
    });

    test('truncated or empty signature: refused', () async {
      for (final s in [goodSig.sublist(0, 63), Uint8List(0)]) {
        sigBody = s;
        await expectLater(run(sig: sigAsset()), bad());
      }
      expect(left(), isEmpty);
    });

    test('no .sig asset: refused before anything is downloaded', () async {
      await expectLater(run(), bad());
      expect(hits, isEmpty);
      expect(Directory('${tmp.path}/updates').existsSync(), isFalse);
    });

    test('right signature but wrong digest: refused', () async {
      await expectLater(run(sig: sigAsset(), sha: '00' * 32), emitsThrough(emitsError(isA<UpdateException>())));
      expect(left(), isEmpty);
    });

    test('a file over the size cap is refused without downloading', () async {
      final big = UpdateAsset(name: 'a.apk', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk'), size: kMaxUpdateBytes + 1, sha256: '00' * 32);
      await expectLater(installer.download(big, CancelToken()), emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.corrupt))));
      expect(hits, isEmpty);
    });
  });

  test('a .sig still held open when the delete runs (Windows) stays «badSignature» and is removed', () async {
    sigBody = List.filled(5000, 1);
    final s = UpdateAsset(name: 'a.apk.sig', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk.sig'), size: 64);
    var refusals = 2; // each .part: the first delete meets the handle dio has not closed yet
    final refused = <String>{};
    await IOOverrides.runZoned(
      () => expectLater(
        installer.download(asset(sha256.convert(body).toString()), CancelToken(), sig: s, signed: true),
        emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.badSignature))),
      ),
      createFile: (path) => _HeldFile(Zone.root.run(() => File(path)), () => path.endsWith('.part') && refused.add(path) && refusals-- > 0),
    );
    expect(refused, hasLength(2));
    expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
  });

  test('a .sig larger than the cap is refused while streaming', () async {
    sigBody = List.filled(5000, 1);
    final s = UpdateAsset(name: 'a.apk.sig', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk.sig'), size: 64);
    await expectLater(
      installer.download(asset(sha256.convert(body).toString()), CancelToken(), sig: s, signed: true),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.badSignature))),
    );
    expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
  });

  test('a body over the cap while streaming is refused even when the declared size is small', () async {
    final small = UpdateInstaller(dir: () async => Directory('${tmp.path}/updates'), publicKey: pub, maxBytes: 100000);
    final a = UpdateAsset(name: 'a.apk', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk'), size: 100, sha256: sha256.convert(body).toString());
    await expectLater(small.download(a, CancelToken()), emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.corrupt))));
    expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
  });

  test('cancelled while the signature is fetched: cancelled, nothing left', () async {
    final token = CancelToken();
    onSigRequest = token.cancel;
    final s = UpdateAsset(name: 'a.apk.sig', url: Uri.parse('http://127.0.0.1:${server.port}/a.apk.sig'), size: 64);
    await expectLater(
      installer.download(asset(sha256.convert(body).toString()), token, sig: s, signed: true),
      emitsThrough(emitsError(isA<UpdateException>().having((e) => e.kind, 'kind', UpdateFailure.cancelled))),
    );
    expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
  });

  test('the built-in public key is 32 bytes and a missing file is refused, not thrown', () async {
    expect(base64Decode(kUpdatePublicKey), hasLength(32));
    expect(await verifyUpdateSignature(File('${tmp.path}/none'), goodSig, publicKey: pub), isFalse);
  });

  test('updatesDir uses the per-user cache folder on Linux', () async {
    expect((await updatesDir(env: {}, tmp: () async => Directory('/t'), cache: () async => Directory('/c'), linux: true)).path, p.join('/c', 'updates'));
  });
}
