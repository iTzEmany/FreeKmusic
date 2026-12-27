import 'dart:io';

import 'package:codecore/data/settings/jam_secret_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

void main() {
  late Directory dir;
  setUp(() => dir = tempDir('secrets'));

  File file() => File('${dir.path}/jam_secrets.json');

  test('a damaged file never puts its content in the log', () async {
    file().writeAsStringSync('{"discogsToken":"SecretToken123"');
    final lines = <String>[];
    final old = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add('$m');
    addTearDown(() => debugPrint = old);
    expect(await FileJamSecretStore(dir.path).read(discogsTokenKey), isNull);
    debugPrint = old;
    expect(lines, isNotEmpty);
    expect(lines.where((l) => l.contains('SecretToken123')), isEmpty);
  });

  test('only its owner reads the file', () async {
    await FileJamSecretStore(dir.path).write(discogsTokenKey, 'SecretToken123');
    expect(file().statSync().mode & 0x3F, 0, reason: 'no bit for group and others');
    expect(await FileJamSecretStore(dir.path).read(discogsTokenKey), 'SecretToken123');
  }, skip: Platform.isWindows ? 'POSIX modes' : false);
}
