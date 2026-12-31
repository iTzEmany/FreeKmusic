import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleListener, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../core/theme/cc_colors.dart';
import '../core/theme/wallpaper_theme.dart';

/// Whether the file is there, and the last good colours read from it (null: never).
typedef WallpaperTheme = ({bool exists, CcColors? colors});

/// The file of «Sfondo del PC»; null where the theme does not exist. `main` sets it on Linux only,
/// so no test reads the real home.
final wallpaperThemeFileProvider = Provider<File?>((_) => null);

/// What `main` read before the first frame (no flash of another theme).
final wallpaperThemeInitialProvider = Provider<WallpaperTheme>((_) => (exists: false, colors: null));

final wallpaperThemeDebounceProvider = Provider<Duration>((_) => const Duration(milliseconds: 300));

/// The computer woke from sleep: a change made meanwhile may have raised no event. `main` wires logind.
final wallpaperWakeProvider = Provider<Stream<void> Function()>((_) => Stream<void>.empty);

/// The read `main` waits for before the first frame, only when the theme is in use: the app opens
/// with the colours of now. Too slow or broken: Notte until a later read.
Future<WallpaperTheme?> readStartupWallpaper(File? file, String theme) async {
  if (file == null || theme != kWallpaperTheme) return null;
  return readWallpaperTheme(file).timeout(
    const Duration(milliseconds: 500),
    onTimeout: () {
      AppLog.w('wallpaper theme: too slow to read at start');
      return (exists: true, colors: null);
    },
  );
}

/// Problems already in the log: each is written once, not at every event.
final _loggedProvider = Provider<Set<String>>((_) => <String>{});

/// Reads [file] on top of [previous]: a broken or half-written file keeps the previous colours.
Future<WallpaperTheme> readWallpaperTheme(File file, {WallpaperTheme? previous, Set<String>? logged}) async {
  void log(String problem, [Object? error]) {
    if (logged?.add(problem) ?? true) AppLog.w('wallpaper theme: $problem', error);
  }

  try {
    // One byte past the cap is enough to know the file is too large.
    final bytes = await file
        .openRead(0, kMaxWallpaperThemeBytes + 1)
        .fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
    if (bytes.length > kMaxWallpaperThemeBytes) throw const FormatException('file too large');
    final parsed = parseWallpaperTheme(utf8.decode(bytes));
    if (parsed.invalid.isNotEmpty) log('missing or invalid colours ${parsed.invalid.join(', ')}');
    return (exists: true, colors: parsed.colors);
  } on FormatException catch (e) {
    log('not read, ${e.message}');
    return (exists: true, colors: previous?.colors);
  } on FileSystemException catch (e) {
    final exists = await file.exists();
    if (exists) log('not readable', e);
    return (exists: exists, colors: previous?.colors);
  }
}

/// Reads the file and follows it while someone listens (the theme in use, or the picker). The
/// directory is watched, not the file: writers replace it by rename, and it may not exist yet.
/// Read again when the window gets the focus back and on wake, should an event have been lost.
class WallpaperThemeNotifier extends Notifier<WallpaperTheme> {
  File? _file;
  StreamSubscription<FileSystemEvent>? _events;
  String? _watched;
  Timer? _debounce;
  int _read = 0;

  @override
  WallpaperTheme build() {
    _file = ref.watch(wallpaperThemeFileProvider);
    ref.onDispose(_stop);
    if (_file != null) {
      // Watch first, then read: a change between `main`'s read and here is not lost.
      _watch();
      final focus = AppLifecycleListener(onResume: _refresh);
      final wake = ref.watch(wallpaperWakeProvider)().listen(
        (_) => _refresh(),
        onError: (Object e) => AppLog.i('wallpaper theme: no wake events: $e'),
      );
      ref.onDispose(() {
        focus.dispose();
        fireAndLog(wake.cancel(), 'wallpaper theme: stop wake');
      });
      fireAndLog(Future.microtask(reload), 'wallpaper theme: read');
    }
    return ref.read(wallpaperThemeInitialProvider);
  }

  /// Watches the nearest existing directory above the file.
  void _watch() {
    var dir = _file!.parent;
    while (!dir.existsSync() && dir.parent.path != dir.path) {
      dir = dir.parent;
    }
    if (dir.path == _watched) return;
    _unwatch();
    _watched = dir.path;
    // A watch refused (inotify limit, unreadable directory) sends an error and then done: retrying on a
    // timer would loop, so the next focus or wake is the next try.
    var failed = false;
    _events = dir.watch().listen(
      _onEvent,
      onError: (Object e) {
        failed = true;
        if (ref.read(_loggedProvider).add('watch ${dir.path}')) AppLog.w('wallpaper theme: watch failed', e);
      },
      onDone: () {
        _watched = null;
        // The watched directory is gone: look again.
        if (!failed) _schedule();
      },
    );
  }

  void _onEvent(FileSystemEvent event) {
    final path = _file!.path;
    // The watched directory itself went away: its watch is dead even if a new one takes its name.
    final watched = _watched;
    if (watched != null &&
        (event is FileSystemDeleteEvent || event is FileSystemMoveEvent) &&
        (p.equals(event.path, watched) || p.isWithin(event.path, watched))) {
      _watched = null;
    }
    bool onTheWay(String? changed) => changed != null && (p.equals(changed, path) || p.isWithin(changed, path));
    if (onTheWay(event.path) || (event is FileSystemMoveEvent && onTheWay(event.destination))) _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(ref.read(wallpaperThemeDebounceProvider), _refresh);
  }

  void _refresh() {
    if (!ref.mounted) return;
    _watch();
    fireAndLog(reload(), 'wallpaper theme: read');
  }

  Future<void> reload() async {
    final file = _file;
    if (file == null || !ref.mounted) return;
    final n = ++_read;
    final next = await readWallpaperTheme(file, previous: state, logged: ref.read(_loggedProvider));
    // A newer read, or nobody left: this one is stale.
    if (ref.mounted && n == _read) state = next;
  }

  @visibleForTesting
  bool get watching => _events != null || (_debounce?.isActive ?? false);

  void _stop() {
    _debounce?.cancel();
    _unwatch();
    _watched = null;
  }

  void _unwatch() {
    final events = _events;
    _events = null;
    if (events != null) fireAndLog(events.cancel(), 'wallpaper theme: unwatch');
  }
}

final wallpaperThemeProvider = NotifierProvider.autoDispose<WallpaperThemeNotifier, WallpaperTheme>(
  WallpaperThemeNotifier.new,
);
