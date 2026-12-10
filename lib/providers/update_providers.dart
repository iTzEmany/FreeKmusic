import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_info.dart';
import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../services/online/net/update_checker.dart';
import '../services/update/android_update.dart';
import '../services/update/desktop_update.dart';
import '../services/update/update_installer.dart';
import '../services/update/whats_new.dart';
import '../services/update/update_target.dart';
import 'database_providers.dart' show trackRepositoryProvider;
import 'issue_providers.dart' show linkOpenerProvider;
import 'online_providers.dart';
import 'settings_providers.dart';
import 'settings_save.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'startup_providers.dart';

/// The repository to ask; overridden in tests.
final releaseRepoProvider = Provider<String>((ref) => kReleaseRepo);

final updateCheckerProvider = Provider<UpdateChecker?>((ref) {
  final repo = ref.watch(releaseRepoProvider);
  if (repo.isEmpty) return null;
  return UpdateChecker(ref.watch(webClientProvider), repo: repo, current: kAppVersion);
});

/// «Aggiornata alla X»: when to show it and with which notes.
final whatsNewProvider = Provider<WhatsNew>((ref) {
  final repo = ref.watch(releaseRepoProvider);
  final tracks = ref.read(trackRepositoryProvider);
  return WhatsNew(
    ref.read(settingsStoreProvider),
    current: kAppVersion,
    url: 'https://github.com/$repo/releases/tag/v$kAppVersion',
    hasData: tracks.hasAny,
    load: (version) => rootBundle.loadString('release-notes/$version.md'),
  );
});

/// The notes to show once after an update; null for no page. Starts once the app is settled.
final whatsNewOnStartProvider = FutureProvider<UpdateInfo?>((ref) async {
  await ref.watch(startupSettledProvider.future);
  return ref.read(whatsNewProvider).atStart();
}, retry: (_, _) => null);

/// «Controlla all'avvio»: off by default.
class CheckUpdatesOnStartNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(settingsStoreProvider).readCheckUpdatesOnStart();

  void set(bool on) {
    state = on;
    fireAndLog(persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeCheckUpdatesOnStart(on), 'the update setting'), 'save update setting');
  }
}

final checkUpdatesOnStartProvider =
    NotifierProvider<CheckUpdatesOnStartNotifier, bool>(CheckUpdatesOnStartNotifier.new);

int _epochDay(DateTime now) => now.toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

/// The check made once at start-up (when enabled): at most one a day, a
/// failure is silent. The new release, or null.
final updateOnStartProvider = FutureProvider<UpdateInfo?>(
  (ref) async {
    final checker = ref.watch(updateCheckerProvider);
    if (checker == null || !ref.read(checkUpdatesOnStartProvider)) return null;
    await ref.watch(startupSettledProvider.future);
    final store = ref.read(settingsStoreProvider);
    final today = _epochDay(DateTime.now());
    if (store.readLastUpdateCheckDay() == today) return null;
    final r = await checker.check();
    // A failed or rate-limited check leaves the day alone, so the next start tries again.
    if (r.status == UpdateStatus.newer || r.status == UpdateStatus.upToDate) await store.writeLastUpdateCheckDay(today);
    return r.status == UpdateStatus.newer ? r.info : null;
  },
  retry: (_, _) => null,
);

final androidUpdateProvider = Provider<AndroidUpdate>((ref) => AndroidUpdate());
final desktopUpdateProvider = Provider<DesktopUpdate>((ref) => DesktopUpdate());
final updateInstallerProvider = Provider<UpdateInstaller>((ref) => UpdateInstaller());
final updatesDirProvider = Provider<Future<Directory> Function()>((ref) => updatesDir);

/// What this install updates to; null when there is no file for it.
final updateTargetProvider = FutureProvider<UpdateTarget?>((ref) async {
  try {
    return await detectUpdateTarget(androidAbi: ref.read(androidUpdateProvider).abi);
  } on Object catch (e, st) {
    AppLog.w('could not tell which update file fits', e, st);
    return null;
  }
});

/// Empties the updates folder once the app has settled. Watch it from the app root.
final updatesCleanupProvider = Provider<void>((ref) {
  ref.read(startupSettledProvider.future).then((_) {
    // Not while a download or an install is going on.
    if (ref.mounted && !ref.read(updateDownloadProvider.notifier).busy) {
      unawaited(clearUpdatesDir(ref.read(updatesDirProvider)));
    }
  }, onError: (Object e, StackTrace st) => AppLog.w('updates cleanup skipped', e, st));
});

enum UpdatePhase { idle, confirmSize, downloading, ready, error, differentSigner, needsPermission }

class UpdateDownloadState {
  const UpdateDownloadState(this.phase, {this.asset, this.received = 0, this.failure, this.path});

  final UpdatePhase phase;
  final UpdateAsset? asset;
  final int received;

  /// With [UpdatePhase.error].
  final UpdateFailure? failure;

  /// With [UpdatePhase.ready] on Flatpak: the downloaded bundle, for the install command.
  final String? path;
}

/// The update flow: pick the file, ask on a metered network (D-656), download,
/// verify, install. Files that do not install themselves open in the browser.
class UpdateDownloadNotifier extends Notifier<UpdateDownloadState> {
  UpdateInfo? _info;
  UpdateTarget? _target;
  CancelToken? _cancel;
  File? _file;
  bool _starting = false;
  bool _resuming = false;

  /// A flow is going on (or starting): the updates folder must be left alone.
  bool get busy => _starting || state.phase != UpdatePhase.idle;

  @override
  UpdateDownloadState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const UpdateDownloadState(UpdatePhase.idle);
  }

  Future<void> start(UpdateInfo info) async {
    if (_starting || state.phase == UpdatePhase.downloading) return;
    _starting = true;
    try {
      await _start(info);
    } on Object catch (e, st) {
      AppLog.w('update start failed', e, st);
      if (ref.mounted) state = const UpdateDownloadState(UpdatePhase.error, failure: UpdateFailure.installFailed);
    } finally {
      _starting = false;
    }
  }

  Future<void> _start(UpdateInfo info) async {
    _info = info;
    final target = _target = await ref.read(updateTargetProvider.future);
    final asset = target == null ? null : pickUpdateAsset(info.assets, target);
    if (asset == null) return _browse(info.url, null);
    // Without a digest the file cannot be checked: no point in downloading it.
    if (!(selfInstalls(target!.kind) || target.kind == UpdateKind.flatpak) || asset.sha256 == null) return _browse(asset.url.toString(), asset);
    // A desktop release without its .sig cannot be verified either: the release page, not an error.
    if (_needsSig(target.kind) && _sigOf(info, asset) == null) {
      AppLog.w('no .sig asset for ${asset.name}: opening the release instead of installing');
      return _browse(asset.url.toString(), asset);
    }
    if ((await ref.read(networkProbeProvider).current()).metered) {
      state = UpdateDownloadState(UpdatePhase.confirmSize, asset: asset);
      return;
    }
    await _download(asset);
  }

  static bool _needsSig(UpdateKind k) => k == UpdateKind.windows || k == UpdateKind.appImage;
  static UpdateAsset? _sigOf(UpdateInfo i, UpdateAsset a) => i.assets.where((x) => x.name == '${a.name}.sig').firstOrNull;

  Future<void> _browse(String url, UpdateAsset? asset) async {
    if (!await ref.read(linkOpenerProvider).open(url) && ref.mounted) {
      state = UpdateDownloadState(UpdatePhase.error, asset: asset, failure: UpdateFailure.installFailed);
    }
  }

  /// After [UpdatePhase.confirmSize].
  Future<void> confirm() async {
    final a = state.asset;
    if (state.phase == UpdatePhase.confirmSize && a != null) await _download(a);
  }

  void cancel() {
    _cancel?.cancel();
    if (state.phase == UpdatePhase.confirmSize) state = const UpdateDownloadState(UpdatePhase.idle);
  }

  Future<void> retry() async {
    final i = _info;
    if (i != null) await start(i);
  }

  /// Back from the unknown-sources setting: installs the file already
  /// downloaded once the permission is granted, else starts over.
  Future<void> resumeInstall() async {
    final a = state.asset;
    final f = _file;
    if (_resuming || state.phase != UpdatePhase.needsPermission || a == null) return;
    _resuming = true;
    try {
      if (!await ref.read(androidUpdateProvider).canInstall() || !ref.mounted) return;
      if (f != null && f.existsSync()) return await _install(a, f);
      await retry();
    } finally {
      _resuming = false;
    }
  }

  Future<void> _download(UpdateAsset asset) async {
    final cancel = _cancel = CancelToken();
    state = UpdateDownloadState(UpdatePhase.downloading, asset: asset);
    File? file;
    final clock = Stopwatch()..start();
    var shown = 0;
    final target = _target!;
    final signed = _needsSig(target.kind);
    final sig = signed && _info != null ? _sigOf(_info!, asset) : null;
    try {
      await for (final e in ref.read(updateInstallerProvider).download(asset, cancel, sig: sig, signed: signed)) {
        if (!ref.mounted) return;
        file = e.file;
        // Not a rebuild of the UI at every chunk.
        if (file == null && (clock.elapsedMilliseconds >= 250 || e.received - shown >= e.total / 100)) {
          shown = e.received;
          clock.reset();
          state = UpdateDownloadState(UpdatePhase.downloading, asset: asset, received: e.received);
        }
      }
    } on UpdateException catch (e) {
      if (!ref.mounted) return;
      state = e.kind == UpdateFailure.cancelled
          ? const UpdateDownloadState(UpdatePhase.idle)
          : UpdateDownloadState(UpdatePhase.error, asset: asset, failure: e.kind);
      return;
    }
    if (file != null && ref.mounted) await _install(asset, file);
  }

  Future<void> _install(UpdateAsset asset, File file) async {
    _file = file;
    final target = _target!;
    UpdateDownloadState done(UpdatePhase p, [UpdateFailure? f]) => UpdateDownloadState(p, asset: asset, failure: f);
    try {
      if (target.kind == UpdateKind.androidFull || target.kind == UpdateKind.androidLite) {
        final android = ref.read(androidUpdateProvider);
        final r = await android.install(file.path);
        if (!ref.mounted) return;
        state = switch (r) {
          AndroidInstallResult.started => done(UpdatePhase.ready),
          AndroidInstallResult.needsPermission => done(UpdatePhase.needsPermission),
          AndroidInstallResult.differentSigner => done(UpdatePhase.differentSigner),
          AndroidInstallResult.failed => done(UpdatePhase.error, UpdateFailure.installFailed),
        };
        if (ref.mounted && state.phase == UpdatePhase.needsPermission) await android.openInstallSettings();
      } else if (target.kind == UpdateKind.flatpak) {
        // No execution from the sandbox: the page shows the command.
        state = UpdateDownloadState(UpdatePhase.ready, asset: asset, path: file.path);
      } else {
        final ok = await ref.read(desktopUpdateProvider).install(file, target, fallback: asset.url);
        if (!ref.mounted) return;
        state = ok ? done(UpdatePhase.ready) : done(UpdatePhase.error, UpdateFailure.installFailed);
      }
    } on Object catch (e, st) {
      AppLog.w('update install failed', e, st);
      if (!ref.mounted) return;
      state = done(UpdatePhase.error, UpdateFailure.installFailed);
    }
  }
}

final updateDownloadProvider = NotifierProvider<UpdateDownloadNotifier, UpdateDownloadState>(
  UpdateDownloadNotifier.new,
);
