import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/settings/json_file_store.dart';
import 'package:codecore/services/update/desktop_update.dart';
import 'package:codecore/services/update/update_target.dart';

// File modes and read-only folders are POSIX: the AppImage path runs on Linux only.
final Object _posixOnly = Platform.isWindows ? 'POSIX file modes' : false;

void main() {
  late Directory dir;
  late List<List<String>> started;
  late List<int> exits;
  var probeExit = 0; // exit code of `<new AppImage> --appimage-version`
  final url = Uri.parse('https://example.com/a');

  setUp(() {
    dir = Directory.systemTemp.createTempSync('desktop_update');
    started = [];
    exits = [];
    probeExit = 0;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  DesktopUpdate make({Map<String, String> env = const {}, String? browser, ProcessRunner? run, AppImageProbe? probe}) =>
      DesktopUpdate(
        start: (exe, args) async => started.add([exe, ...args]),
        run: run ?? (exe, args) => Process.run(exe, args),
        probe: probe ?? (exe) async => probeExit,
        exitApp: exits.add,
        env: env,
        browserCommand: browser ?? 'xdg-open',
      );

  UpdateTarget target(UpdateKind k) => UpdateTarget(kind: k);

  test('windows starts the silent setup and exits', () async {
    final setup = File('${dir.path}/setup.exe')..writeAsStringSync('x');
    expect(await make().install(setup, target(UpdateKind.windows)), isTrue);
    expect(started.single, [
      setup.path,
      '/SILENT',
      '/SUPPRESSMSGBOXES',
      '/NORESTART',
      '/CLOSEAPPLICATIONS',
    ]);
    expect(exits, [0]);
  });

  test('the pending settings are flushed before the setup starts', () async {
    final events = <String>[];
    final store = await JsonFileStore.open(dir, writer: (_) async => events.add('flush'));
    addTearDown(() async {
      desktopSettingsFile = null;
      await store.close();
    });
    desktopSettingsFile = store;
    await store.setInt('a', 1);
    final setup = File('${dir.path}/setup.exe')..writeAsStringSync('x');
    final u = DesktopUpdate(
      start: (exe, args) async => events.add('start'),
      run: (exe, args) => Process.run(exe, args),
      exitApp: (_) => events.add('exit'),
      env: const {},
      browserCommand: 'xdg-open',
    );
    expect(await u.install(setup, target(UpdateKind.windows)), isTrue);
    expect(events, ['flush', 'start', 'exit']);
  });

  test(
    'appImage replaces the old file, makes it executable and restarts',
    () async {
      final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
      final fresh = File('${dir.path}/dl/new')
        ..createSync(recursive: true)
        ..writeAsStringSync('new');
      await make(env: {'APPIMAGE': old.path})
          .install(fresh, target(UpdateKind.appImage), fallback: url);
      expect(old.readAsStringSync(), 'new');
      expect(old.statSync().mode & 0x49, 0x49); // executable bits
      expect(File('${old.path}.new').existsSync(), isFalse);
      expect(started.single, [old.path]);
      expect(exits, [0]);
    },
    skip: _posixOnly,
  );

  test('new AppImage fails its start probe: old one intact, no .new or .old, nothing launched', () async {
    final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    probeExit = 1;
    expect(await make(env: {'APPIMAGE': old.path}).install(fresh, target(UpdateKind.appImage), fallback: url), isFalse);
    expect(old.readAsStringSync(), 'old');
    expect(File('${old.path}.new').existsSync(), isFalse);
    expect(File('${old.path}.old').existsSync(), isFalse);
    expect(started.single, ['xdg-open', url.toString()]);
    expect(exits, isEmpty);
  }, skip: _posixOnly);

  test('the new AppImage does not start after the swap: the old one is put back', () async {
    final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    final u = DesktopUpdate(
      start: (exe, args) async {
        if (exe == old.path) throw const ProcessException('x', []);
        started.add([exe, ...args]);
      },
      run: (exe, args) => Process.run(exe, args),
      probe: (exe) async => 0,
      exitApp: exits.add,
      env: {'APPIMAGE': old.path},
      browserCommand: 'xdg-open',
    );
    expect(await u.install(fresh, target(UpdateKind.appImage), fallback: url), isFalse);
    expect(old.readAsStringSync(), 'old');
    expect(File('${old.path}.old').existsSync(), isFalse);
    expect(File('${old.path}.new').existsSync(), isFalse);
    expect(exits, isEmpty);
  }, skip: _posixOnly);

  test('the new file cannot be put in place after the old moved aside: the old one is restored', () async {
    final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    // The probe removes the staged file, so the final rename fails.
    final u = make(env: {'APPIMAGE': old.path}, probe: (exe) async {
      File(exe).deleteSync();
      return 0;
    });
    expect(await u.install(fresh, target(UpdateKind.appImage), fallback: url), isFalse);
    expect(old.readAsStringSync(), 'old');
    expect(File('${old.path}.old').existsSync(), isFalse);
    expect(exits, isEmpty);
  }, skip: _posixOnly);

  test('a stale .old is replaced, and .old is deleted after a successful start', () async {
    final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
    File('${old.path}.old').writeAsStringSync('stale');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    expect(await make(env: {'APPIMAGE': old.path}).install(fresh, target(UpdateKind.appImage), fallback: url), isTrue);
    expect(old.readAsStringSync(), 'new');
    expect(File('${old.path}.old').existsSync(), isFalse);
  }, skip: _posixOnly);

  test('probeAppImage returns the exit code of the file', () async {
    final f = File('${dir.path}/probe.sh')..writeAsStringSync('#!/bin/sh\nexit 3\n');
    await Process.run('chmod', ['755', f.path]);
    expect(await probeAppImage(f.path), 3);
  }, skip: _posixOnly);

  test('appImage in a read-only folder opens the browser', () async {
    final ro = Directory('${dir.path}/ro')..createSync();
    final old = File('${ro.path}/App.AppImage')..writeAsStringSync('old');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    await Process.run('chmod', ['555', ro.path]);
    try {
      final ok = await make(env: {'APPIMAGE': old.path})
          .install(fresh, target(UpdateKind.appImage), fallback: url);
      expect(ok, isFalse);
    } finally {
      await Process.run('chmod', ['755', ro.path]);
    }
    expect(old.readAsStringSync(), 'old');
    expect(started.single, ['xdg-open', url.toString()]);
    expect(exits, isEmpty);
  }, skip: _posixOnly);
  test('deb, flatpak and zip open the browser', () async {
    final f = File('${dir.path}/x')..writeAsStringSync('x');
    for (final k in [UpdateKind.deb, UpdateKind.flatpak, UpdateKind.linuxZip]) {
      await make().install(f, target(k), fallback: url);
    }
    expect(started, everyElement(['xdg-open', url.toString()]));
    expect(started, hasLength(3));
  });

  test('macOS opens the browser with open', () async {
    await make(
      browser: 'open',
    ).install(File('${dir.path}/x'), target(UpdateKind.macos), fallback: url);
    expect(started.single, ['open', url.toString()]);
  });

  test('openBrowser returns false when the process cannot start', () async {
    final d = DesktopUpdate(
      start: (exe, args) => throw const ProcessException('xdg-open', []),
      exitApp: exits.add,
      env: const {},
      browserCommand: 'xdg-open',
    );
    expect(await d.openBrowser(url), isFalse);
  });

  test('chmod fails: old AppImage untouched, no .new left, browser opens', () async {
    final old = File('${dir.path}/App.AppImage')..writeAsStringSync('old');
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    final ok = await make(env: {'APPIMAGE': old.path}, run: (e, a) async => ProcessResult(0, 1, '', 'no'))
        .install(fresh, target(UpdateKind.appImage), fallback: url);
    expect(ok, isFalse);
    expect(old.readAsStringSync(), 'old');
    expect(File('${old.path}.new').existsSync(), isFalse);
    expect(started.single, ['xdg-open', url.toString()]);
    expect(exits, isEmpty);
  });

  test('APPIMAGE missing or empty: browser, nothing written next to the cwd', () async {
    final fresh = File('${dir.path}/new')..writeAsStringSync('new');
    for (final env in [<String, String>{}, {'APPIMAGE': ''}]) {
      expect(await make(env: env).install(fresh, target(UpdateKind.appImage), fallback: url), isFalse);
    }
    expect(started, everyElement(['xdg-open', url.toString()]));
    expect(started, hasLength(2));
    expect(File('.new').existsSync(), isFalse);
  });

  test('Windows browser is rundll32 with the file protocol handler', () async {
    await make(browser: 'rundll32').openBrowser(url);
    expect(started.single, ['rundll32', 'url.dll,FileProtocolHandler', url.toString()]);
  });
}
