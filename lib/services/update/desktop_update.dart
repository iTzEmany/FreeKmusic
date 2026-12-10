import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/fire_and_log.dart';
import '../../data/settings/json_file_store.dart' show flushDesktopSettings;
import 'update_target.dart';

typedef DetachedStarter = Future<void> Function(String exe, List<String> args);
/// Exit code of `<exe> --appimage-version`; -1 when it did not answer in time (the process is killed).
typedef AppImageProbe = Future<int> Function(String exe);

Future<int> probeAppImage(String exe) async {
  final proc = await Process.start(exe, const ['--appimage-version']);
  fireAndLog(proc.stdout.drain<void>(), 'AppImage probe stdout');
  fireAndLog(proc.stderr.drain<void>(), 'AppImage probe stderr');
  return proc.exitCode.timeout(
    const Duration(seconds: 20),
    onTimeout: () {
      proc.kill(ProcessSignal.sigkill);
      return -1;
    },
  );
}

typedef ProcessRunner = Future<ProcessResult> Function(
  String exe,
  List<String> args,
);

/// Default [DetachedStarter]: the child outlives this process.
Future<void> startDetached(String exe, List<String> args) =>
    Process.start(exe, args, mode: ProcessStartMode.detached);

/// Installs a downloaded update on desktop: silent Inno Setup on Windows,
/// in-place AppImage swap on Linux; every other package opens the browser.
class DesktopUpdate {
  DesktopUpdate({
    DetachedStarter? start,
    ProcessRunner? run,
    AppImageProbe? probe,
    void Function(int code)? exitApp,
    Map<String, String>? env,
    String? browserCommand,
  }) : _start = start ?? startDetached,
       _run = run ?? Process.run,
       _probe = probe ?? probeAppImage,
       _exit = exitApp ?? exit,
       _env = env ?? Platform.environment,
       _browser =
           browserCommand ??
           (Platform.isMacOS
               ? 'open'
               : Platform.isWindows
               ? 'rundll32'
               : 'xdg-open');

  final DetachedStarter _start;
  final ProcessRunner _run;
  final AppImageProbe _probe;
  final void Function(int) _exit;
  final Map<String, String> _env;
  final String _browser;

  /// True when the update started (the app then exits); false when it fell
  /// back to the browser ([fallback], the asset URL) or could not run.
  Future<bool> install(File f, UpdateTarget t, {Uri? fallback}) async {
    var done = false;
    await flushDesktopSettings(); // before the setup or the new AppImage can start a process on settings.json
    if (t.kind == UpdateKind.windows) {
      // /CLOSEAPPLICATIONS: running yt-dlp/ffmpeg children may stay locked (to try on Windows).
      done = await _launch(f.path, const [
        '/SILENT',
        '/SUPPRESSMSGBOXES',
        '/NORESTART',
        '/CLOSEAPPLICATIONS',
      ]);
    } else if (t.kind == UpdateKind.appImage) {
      done = await _replaceAppImage(f);
    }
    if (done) {
      _exit(0);
      return true;
    }
    if (fallback != null) await openBrowser(fallback);
    return false;
  }

  /// False when nothing could open [url]; never throws. On Android/iOS no
  /// process is started (the caller uses LinkOpener).
  Future<bool> openBrowser(Uri url) => Platform.isAndroid || Platform.isIOS
      ? Future.value(false)
      : _launch(
          _browser,
          _browser == 'rundll32'
              ? ['url.dll,FileProtocolHandler', url.toString()]
              : [url.toString()],
        );

  Future<bool> _launch(String exe, List<String> args) async {
    try {
      await _start(exe, args);
      return true;
    } on Object catch (e, st) {
      AppLog.w('starting $exe failed', e, st);
      return false;
    }
  }

  /// False when the swap or the restart did not happen. The old file stays until the new one
  /// passed a start probe and is in place; if the restart fails the old one is put back.
  /// Never throws: every cleanup step is logged and survived.
  Future<bool> _replaceAppImage(File downloaded) async {
    final current = _env['APPIMAGE'];
    if (current == null || current.isEmpty) return false;
    final staged = File('$current.new');
    final backup = File('$current.old');
    var swapped = false;
    try {
      await downloaded.copy(staged.path);
      final chmod = await _run('chmod', ['755', staged.path]);
      if (chmod.exitCode != 0) throw ProcessException('chmod', [staged.path]);
      // appimagetool embeds the type2 runtime, which handles `--appimage-version` before mounting:
      // prints its version to stderr and exit(0) (github.com/AppImage/type2-runtime, src/runtime/runtime.c
      // ~l.1526, checked 2026-12-10). It proves a runnable AppImage, not that the app itself starts.
      final code = await _probe(staged.path);
      if (code != 0) throw ProcessException(staged.path, const ['--appimage-version'], 'probe exit $code', code);
      await _quiet(backup.delete, backup); // a stale .old of an earlier update
      await File(current).rename(backup.path);
      swapped = true;
      await staged.rename(current);
    } on Object catch (e, st) {
      AppLog.w('AppImage update in ${p.dirname(current)} failed, the old one is kept', e, st);
      await _quiet(staged.delete, staged);
      if (swapped) await _restore(current, backup);
      return false;
    }
    if (await _launch(current, const [])) {
      await _quiet(backup.delete, backup);
      return true;
    }
    // The new file does not start: back to the old one.
    await _restore(current, backup);
    return false;
  }

  Future<void> _restore(String current, File backup) async {
    try {
      await backup.rename(current); // rename replaces a half-written new file on POSIX
    } on Object catch (e, st) {
      AppLog.w('could not put the old AppImage back from ${backup.path}', e, st);
    }
  }

  /// Deletes [f] if it exists; a failure is only logged.
  Future<void> _quiet(Future<FileSystemEntity> Function() delete, File f) async {
    try {
      if (await f.exists()) await delete();
    } on Object catch (e, st) {
      AppLog.w('could not delete ${f.path}', e, st);
    }
  }
}
