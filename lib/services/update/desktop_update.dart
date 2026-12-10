import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../data/settings/json_file_store.dart' show flushDesktopSettings;
import 'update_target.dart';

typedef DetachedStarter = Future<void> Function(String exe, List<String> args);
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
    void Function(int code)? exitApp,
    Map<String, String>? env,
    String? browserCommand,
  }) : _start = start ?? startDetached,
       _run = run ?? Process.run,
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
      // shortcut: --appimage-version proves the file is a runnable AppImage, not that the app itself starts.
      final probe = await _run(staged.path, const ['--appimage-version']).timeout(const Duration(seconds: 20));
      if (probe.exitCode != 0) throw ProcessException(staged.path, const ['--appimage-version'], '${probe.stderr}', probe.exitCode);
      if (await backup.exists()) await backup.delete();
      await File(current).rename(backup.path);
      swapped = true;
      await staged.rename(current);
    } on Object catch (e, st) {
      AppLog.w('AppImage update in ${p.dirname(current)} failed, the old one is kept', e, st);
      if (await staged.exists()) await staged.delete();
      if (swapped && !await File(current).exists()) await backup.rename(current);
      return false;
    }
    if (await _launch(current, const [])) {
      if (await backup.exists()) await backup.delete();
      return true;
    }
    // The new file does not start: back to the old one.
    await File(current).delete();
    await backup.rename(current);
    return false;
  }
}
