import 'dart:io';

import 'package:codecore/core/platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

void main() {
  late Directory home;
  setUp(() => home = tempDir('folders'));

  Future<DefaultFolders> resolve(String os, [Map<String, String> env = const {}]) =>
      resolveDefaultFolders(
          platform: os,
          env: {'HOME': home.path, ...env},
          create: false,
          // never the host's xdg-user-dir
          run: (_, _, {environment}) async => ProcessResult(0, 1, '', ''));

  test('Android: library Music, downloads Music/FreeKmusic', () async {
    final f = await resolve('android');
    expect(f.library, '/storage/emulated/0/Music');
    expect(f.downloads, '/storage/emulated/0/Music/FreeKmusic');
  });

  test('Windows: %USERPROFILE%\\Music', () async {
    final f = await resolve('windows', {r'USERPROFILE': r'C:\Users\me'});
    expect(f.library, r'C:\Users\me\Music');
    expect(f.downloads, r'C:\Users\me\Music\FreeKmusic');
  });

  test('macOS: ~/Music', () async {
    final f = await resolve('macos');
    expect(f.library, p.join(home.path, 'Music'));
    expect(f.downloads, p.join(home.path, 'Music', 'FreeKmusic'));
  });

  test('iOS: the app documents folder for both', () async {
    final f = await resolveDefaultFolders(platform: 'ios', documentsDir: () async => '/docs');
    expect((f.library, f.downloads), ('/docs', '/docs'));
  });

  test('Linux: XDG_MUSIC_DIR from the environment', () async {
    final f = await resolve('linux', {'XDG_MUSIC_DIR': r'$HOME/Musica'});
    expect(f.library, p.join(home.path, 'Musica'));
  });

  test('Linux: XDG_MUSIC_DIR from user-dirs.dirs', () async {
    final conf = Directory(p.join(home.path, '.config'))..createSync();
    File(p.join(conf.path, 'user-dirs.dirs'))
        .writeAsStringSync('XDG_DOCUMENTS_DIR="\$HOME/Doc"\nXDG_MUSIC_DIR="\$HOME/Musica"\n');
    final f = await resolve('linux');
    expect(f.library, p.join(home.path, 'Musica'));
    expect(f.downloads, p.join(home.path, 'Musica', 'FreeKmusic'));
  });

  test('Linux: XDG_MUSIC_DIR = \$HOME (disabled) is ignored, in the environment and in user-dirs.dirs', () async {
    expect((await resolve('linux', {'XDG_MUSIC_DIR': home.path})).library, p.join(home.path, 'Music'));
    final conf = Directory(p.join(home.path, '.config'))..createSync();
    File(p.join(conf.path, 'user-dirs.dirs')).writeAsStringSync('XDG_MUSIC_DIR="\$HOME/"\n');
    expect((await resolve('linux')).library, p.join(home.path, 'Music'));
  });

  test('Linux: no configuration falls back to ~/Music', () async {
    final f = await resolve('linux');
    expect(f.library, p.join(home.path, 'Music'));
  });

  test('the folders are created when missing', () async {
    final f = await resolveDefaultFolders(platform: 'macos', env: {'HOME': home.path});
    expect(Directory(f.library).existsSync(), isTrue);
    expect(Directory(f.downloads).existsSync(), isTrue);
  });

  test('Linux: a relative or «/» XDG_MUSIC_DIR is ignored', () async {
    expect((await resolve('linux', {'XDG_MUSIC_DIR': 'Music'})).library, p.join(home.path, 'Music'));
    expect((await resolve('linux', {'XDG_MUSIC_DIR': '/'})).library, p.join(home.path, 'Music'));
  });

  test('without HOME the app documents folder is used, never a relative path', () async {
    final f = await resolveDefaultFolders(
        platform: 'macos', env: {}, create: false, documentsDir: () async => '/docs');
    expect((f.library, f.downloads), ('/docs', '/docs'));
  });
}
