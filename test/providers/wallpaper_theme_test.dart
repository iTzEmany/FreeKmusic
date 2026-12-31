import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppLifecycleState;

import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/wallpaper_theme.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/wallpaper_theme_providers.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/theme_providers.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/delete_dir.dart';
import '../support/temp_dir.dart';

// The theme exists on Linux only, and Windows refuses to replace a file while it is being read.
final _linuxOnly = Platform.isWindows ? 'the wallpaper theme is Linux only' : false;

String theme({String bg = '#14140c', String base = 'dark'}) =>
    '{"v":1,"base":"$base","extra":true,"colors":{"bg":"$bg","surface1":"#202018","surface2":"#2b2a22",'
    '"surface3":"#36352c","accent":"#cdca75","accentSoft":"#e9e78e","onAccent":"#333200","text":"#e6e2d5",'
    '"textMuted":"#cac7b6","textFaint":"#939181","heroBase":"#4a4900","error":"#ffb4ab","new":"#000000"}}';

const olive = Color(0xFF14140C), navy = Color(0xFF062040);

/// As the desktop scripts do: a temporary file renamed over the old one.
void publish(File file, String text) {
  file.parent.createSync(recursive: true);
  (File('${file.path}.tmp')..writeAsStringSync(text)).renameSync(file.path);
}

ProviderContainer make(File? file, {List<Object> extra = const [], Duration debounce = Duration.zero}) {
  final c = ProviderContainer(overrides: [
    wallpaperThemeFileProvider.overrideWithValue(file),
    wallpaperThemeDebounceProvider.overrideWithValue(debounce),
    ...extra.cast(),
  ]);
  addTearDown(c.dispose);
  return c;
}

/// Completes at the first state that [test] accepts.
Future<WallpaperTheme> until(ProviderContainer c, bool Function(WallpaperTheme) test) {
  final done = Completer<WallpaperTheme>();
  final sub = c.listen(wallpaperThemeProvider, (_, next) {
    if (!done.isCompleted && test(next)) done.complete(next);
  }, fireImmediately: true);
  return done.future.whenComplete(sub.close);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  group('parser', () {
    test('a full file, unknown keys ignored', () {
      final r = parseWallpaperTheme(theme());
      expect(r.invalid, isEmpty);
      expect((r.colors.bg, r.colors.error, r.colors.isLight), (olive, const Color(0xFFFFB4AB), false));
    });

    test('a missing or bad token takes the built-in base', () {
      final r = parseWallpaperTheme('{"v":1,"base":"light","colors":{"bg":"#FFF","accent":"cdca75","text":5,"error":"#010203"}}');
      expect(r.colors.bg, CcColors.chiaro.bg);
      expect(r.colors.accent, CcColors.chiaro.accent);
      expect(r.colors.text, CcColors.chiaro.text);
      expect(r.colors.error, const Color(0xFF010203));
      expect(r.colors.isLight, isTrue);
      expect(r.invalid, containsAll(['bg', 'accent', 'text', 'surface1']));
      expect(parseWallpaperTheme('{"v":1,"base":"dark","colors":{}}').colors.bg, CcColors.notte.bg);
    });

    test('not a theme', () {
      for (final bad in [
        theme().replaceFirst('"v":1', '"v":2'),
        theme(base: 'blue'),
        theme().substring(0, 40),
        '[1]',
        '{"v":1,"base":"dark"}',
      ]) {
        expect(() => parseWallpaperTheme(bad), throwsFormatException, reason: bad);
      }
    });

    test('a file over the cap keeps the previous colours, logged once', () async {
      final file = File(p.join(tempDir().path, 'w.json'))
        ..writeAsStringSync(theme() + ' ' * kMaxWallpaperThemeBytes);
      final logged = <String>{};
      const before = (exists: true, colors: CcColors.chiaro);
      for (var i = 0; i < 2; i++) {
        final r = await readWallpaperTheme(file, previous: before, logged: logged);
        expect((r.exists, r.colors), (true, CcColors.chiaro));
      }
      expect(logged, hasLength(1));
    });

    test('the file is under XDG_CONFIG_HOME, else ~/.config', () {
      final base = tempDir().path;
      final tail = p.join('freekmusic', 'themes', 'wallpaper.json');
      expect(wallpaperThemeFile({'XDG_CONFIG_HOME': base, 'HOME': base})!.path, p.join(base, tail));
      expect(wallpaperThemeFile({'XDG_CONFIG_HOME': 'relative', 'HOME': base})!.path, p.join(base, '.config', tail));
      expect(wallpaperThemeFile(const {}), isNull);
    });
  });

  group('live', () {
    test('follows a file replaced by rename; a broken one keeps the colours; deleted', () async {
      final file = File(p.join(tempDir().path, 'themes', 'wallpaper.json'));
      publish(file, theme());
      final c = make(file);
      c.listen(wallpaperThemeProvider, (_, _) {});
      await until(c, (w) => w.colors?.bg == olive);

      publish(file, theme(bg: '#062040'));
      await until(c, (w) => w.colors?.bg == navy);

      publish(file, '{"v":1,');
      await c.read(wallpaperThemeProvider.notifier).reload();
      expect(c.read(wallpaperThemeProvider).colors?.bg, navy);

      file.deleteSync();
      final gone = await until(c, (w) => !w.exists);
      expect(gone.colors?.bg, navy);
    });

    test('a directory that does not exist yet', () async {
      final file = File(p.join(tempDir().path, 'freekmusic', 'themes', 'wallpaper.json'));
      final c = make(file);
      c.listen(wallpaperThemeProvider, (_, _) {});
      expect(c.read(wallpaperThemeProvider).exists, isFalse);
      publish(file, theme());
      await until(c, (w) => w.colors?.bg == olive);
      publish(file, theme(bg: '#062040'));
      await until(c, (w) => w.colors?.bg == navy);
    });

    test('nobody listening: the watcher and timer are cancelled', () async {
      final file = File(p.join(tempDir().path, 'wallpaper.json'));
      publish(file, theme());
      final c = make(file);
      final sub = c.listen(wallpaperThemeProvider, (_, _) {});
      final notifier = c.read(wallpaperThemeProvider.notifier);
      expect(notifier.watching, isTrue);
      await until(c, (w) => w.colors != null);
      sub.close();
      await c.pump();
      expect(notifier.watching, isFalse);
    });
  }, skip: _linuxOnly);

  group('startup and lost events', () {
    File published([String bg = '#14140c']) {
      final file = File(p.join(tempDir().path, 'themes', 'wallpaper.json'));
      publish(file, theme(bg: bg));
      return file;
    }

    test('a file changed since the last run: the first build has the new colours', () async {
      final file = published();
      publish(file, theme(bg: '#062040')); // while the app was closed
      SharedPreferences.setMockInitialValues({'theme': kWallpaperTheme});
      final store = SettingsStore(await SharedPreferences.getInstance());
      final initial = await readStartupWallpaper(file, store.readSettings().theme);
      final c = make(file, extra: [
        settingsStoreProvider.overrideWithValue(store),
        wallpaperThemeInitialProvider.overrideWithValue(initial!),
      ]);
      expect(c.read(themeColorsProvider).bg, navy);
      expect(await readStartupWallpaper(file, 'notte'), isNull);
      expect(await readStartupWallpaper(null, kWallpaperTheme), isNull);
    });

    test('a change between the startup read and the watch is not lost', () async {
      final file = published();
      final initial = await readStartupWallpaper(file, kWallpaperTheme);
      publish(file, theme(bg: '#062040'));
      final c = make(file, extra: [wallpaperThemeInitialProvider.overrideWithValue(initial!)]);
      c.listen(wallpaperThemeProvider, (_, _) {});
      await until(c, (w) => w.colors?.bg == navy);
    });

    test('the directory deleted and made again while running', () async {
      final file = published();
      final c = make(file);
      c.listen(wallpaperThemeProvider, (_, _) {});
      await until(c, (w) => w.colors?.bg == olive);
      await deleteDirRetrying(file.parent);
      await until(c, (w) => !w.exists);
      publish(file, theme(bg: '#062040'));
      await until(c, (w) => w.colors?.bg == navy);
      publish(file, theme()); // the new directory is watched too
      await until(c, (w) => w.colors?.bg == olive);
    });

    test('read again on focus and on wake, without a watch event', () async {
      final file = published();
      final wake = StreamController<void>();
      addTearDown(wake.close);
      // A debounce that never ends here: only focus and wake can read.
      final c = make(file, debounce: const Duration(days: 1), extra: [
        wallpaperWakeProvider.overrideWithValue(() => wake.stream),
      ]);
      c.listen(wallpaperThemeProvider, (_, _) {});
      await until(c, (w) => w.colors?.bg == olive);

      publish(file, theme(bg: '#062040'));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(c, (w) => w.colors?.bg == navy);

      publish(file, theme());
      wake.add(null);
      await until(c, (w) => w.colors?.bg == olive);
    });
  }, skip: _linuxOnly);

  test('a failing watch: no retry loop, one log line, tried again on focus', () async {
    final file = File(p.join(tempDir().path, 'wallpaper.json'));
    publish(file, theme());
    final lines = <String>[];
    final print = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => lines.add('$m');
    addTearDown(() => debugPrint = print);
    var attempts = 0;
    var broken = true;

    await IOOverrides.runZoned(
      () async {
        final c = make(file);
        c.listen(wallpaperThemeProvider, (_, _) {});
        await until(c, (w) => w.colors?.bg == olive);
        await pumpEventQueue();
        expect(attempts, 1);

        for (var i = 0; i < 2; i++) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await pumpEventQueue();
        }
        expect(attempts, 3);
        expect(lines.where((l) => l.contains('wallpaper theme: watch')), hasLength(1));

        broken = false;
        binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        publish(file, theme(bg: '#062040'));
        await until(c, (w) => w.colors?.bg == navy);
        expect(attempts, 4);
      },
      // As the SDK does when inotify refuses: an error, then done.
      fsWatch: (path, events, recursive) {
        attempts++;
        if (!broken) return Zone.root.run(() => Directory(path).watch(events: events, recursive: recursive));
        return Stream.multi((s) {
          s.addError(FileSystemException('Failed to watch path', path));
          s.close();
        });
      },
    );
  }, skip: _linuxOnly);

  group('theme in use', () {
    Future<(ProviderContainer, SharedPreferences)> app(File? file, Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final s = await SharedPreferences.getInstance();
      return (make(file, extra: [settingsStoreProvider.overrideWithValue(SettingsStore(s))]), s);
    }

    test('the colours of the file, live only while selected', () async {
      final file = File(p.join(tempDir().path, 'wallpaper.json'));
      publish(file, theme());
      final (c, _) = await app(file, {'theme': kWallpaperTheme, 'accent': 'blu'});
      final colors = c.listen(themeColorsProvider, (_, _) {});
      expect(colors.read().bg, CcColors.notte.bg, reason: 'nothing read yet');
      await until(c, (w) => w.colors != null);
      expect(colors.read().bg, olive);

      final notifier = c.read(wallpaperThemeProvider.notifier);
      c.read(settingsProvider.notifier).update((s) => s.copyWith(theme: 'chiaro'));
      expect(colors.read().isLight, isTrue);
      await c.pump();
      expect(notifier.watching, isFalse);
    });

    test('where the theme does not exist the value reads as Notte with the accent', () async {
      final (c, _) = await app(null, {'theme': kWallpaperTheme, 'accent': 'blu'});
      expect(c.read(themeColorsProvider).accent, buildPalette(AppThemeId.notte, CcAccent.blu).accent);
      expect(c.read(wallpaperSelectedProvider), isFalse);
    });

    test('the choice stays in the backup; an app that does not know it shows Notte', () async {
      final (_, prefs) = await app(null, {'theme': kWallpaperTheme});
      final json = settingsToJson(prefs);
      SharedPreferences.setMockInitialValues({});
      final fresh = await SharedPreferences.getInstance();
      await applySettingsJson(fresh, json);
      expect(fresh.getString('theme'), kWallpaperTheme);
      expect(appThemeIdFromName(kWallpaperTheme), AppThemeId.notte);
    });
  });
}
