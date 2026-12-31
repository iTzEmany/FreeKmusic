import 'dart:async';
import 'dart:io' show FileSystemException;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/settings/key_value_store.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../core/permissions.dart' show hasAudioPermission;
import '../services/backup/backup_service.dart' show AutoBackupRunner, isBackupDue;
import '../services/scanner/shared_cover_fix.dart';
import '../services/tags/mp3_length_fix.dart';
import 'permission_providers.dart';
import 'folder_actions.dart' show scanIfPermissionLate;
import 'activity_log_providers.dart';
import 'activity_providers.dart' show ActivityItem, ActivityKind;
import '../core/platform.dart' show isAndroid;
import 'backup_providers.dart';
import 'database_providers.dart' show coverRowsRepositoryProvider, trackWriteRepositoryProvider;
import 'enrich_completer_providers.dart';
import 'jam_providers.dart' show jamProvider;
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'player_streams.dart' show isPlayingProvider;
import 'library_providers.dart' show libraryScannerProvider, scanStateProvider;
import 'online_providers.dart' show autoParts;
import 'settings_providers.dart';
import 'user_activity_provider.dart';

/// Resolves once the app is on screen and has settled (the first frame, then
/// a moment): what is not needed to show it (LAN receiving, the update check)
/// waits for this instead of competing with the first frames.
final startupSettledProvider = FutureProvider<void>((ref) async {
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  await Future<void>.delayed(const Duration(seconds: 2));
});

/// Starts the background completion once the app is settled and the scan is
/// over, and again each time the scan ends or a switch of the enrichment
/// changes. Watched from the app's root.
final enrichCompleterStartProvider = Provider<void>((ref) {
  final completer = ref.read(enrichCompleterProvider.notifier);
  // Given here and not read by the completer: the activity list watches the
  // completer, and the busy flag and the Registro listen to the activity list.
  completer.activity = ref.watch(userActivityProvider);
  completer.addLog = ref.read(activityLogProvider.notifier).add;
  ref.listen(scanStateProvider.select((s) => s.running), (was, now) {
    if (was == true && !now) fireAndLog(completer.start(), 'enrich start');
  });
  ref.listen(
    settingsProvider.select((s) => autoParts(s).map((p) => p.name).join(',')),
    (_, _) => fireAndLog(completer.start(), 'enrich start'),
  );
  // Same triggers as the artist countries (D-683): the run leaves early on a Jam or a bad network and must come back.
  ref.listen(jamProvider.select((s) => s.active), (_, _) => fireAndLog(completer.recheck(), 'enrich recheck'));
  ref.listen(settingsProvider.select((s) => s.mobileEnrich), (_, _) => fireAndLog(completer.recheck(), 'enrich recheck'));
  if (isAndroid) {
    // In the background with nothing playing it needs power and a holder; comes back with the app or the music.
    ref.listen(appLifecycleProvider, (_, _) => fireAndLog(completer.recheck(), 'enrich recheck'));
    ref.listen(isPlayingProvider.select((s) => s.value), (_, _) => fireAndLog(completer.recheck(), 'enrich recheck'));
  }
  final net = ref.watch(networkProbeProvider).changes.listen((_) => fireAndLog(completer.recheck(), 'enrich recheck'));
  ref.onDispose(net.cancel);
  fireAndLog(
    ref.read(startupSettledProvider.future).then((_) {
      if (ref.mounted && !ref.read(scanStateProvider).running) {
        fireAndLog(completer.start(), 'enrich start');
      }
    }),
    'after startup',
  );
});

/// Once after the scan (or, with no scan, once settled): the mp3 lengths read wrong before the
/// Info / header-less fix. A flag in the preferences makes it run a single time. Watched from the root.
final mp3LengthFixStartProvider = Provider<void>((ref) {
  Future<void> run() async {
    // Read before any await: the provider may be disposed meanwhile (tests, root rebuild).
    final writes = ref.read(trackWriteRepositoryProvider);
    final coverRows = ref.read(coverRowsRepositoryProvider);
    final scanner = ref.read(libraryScannerProvider);
    final prefs = await openSharedPreferences();
    await Mp3LengthFix(writes, prefs).runOnce();
    await SharedCoverFix(coverRows, scanner, prefs).runOnce();
  }

  ref.listen(scanStateProvider.select((s) => s.running), (was, now) {
    if (was == true && !now) fireAndLog(run(), 'startup fixes');
  });
  fireAndLog(
    ref.read(startupSettledProvider.future).then((_) {
      if (ref.mounted && !ref.read(scanStateProvider).running) fireAndLog(run(), 'startup fixes');
    }),
    'after startup',
  );
});

/// Android: scans when the audio permission is granted after the last scan was skipped for it: at start
/// (once settled) and when [audioPermissionProvider] turns true (the user comes back from the system settings). Watched from the root.
final permissionRescanProvider = Provider<void>((ref) {
  Future<void> check() async {
    if (ref.read(scanStateProvider).running) return;
    await scanIfPermissionLate(
      await openSharedPreferences(),
      hasAudioPermission,
      () => ref.read(scanStateProvider.notifier).scanAll(),
    );
  }

  ref.listen(audioPermissionProvider, (was, now) {
    if (was == false && now) fireAndLog(check(), 'startup check');
  });
  fireAndLog(
    ref.read(startupSettledProvider.future).then((_) {
      if (ref.mounted) fireAndLog(check(), 'startup check');
    }),
    'after startup',
  );
});

/// R-241: the weekly backup, checked once settled and on every resume (no background work).
/// After a failure it waits for the next app start. Not during the onboarding. Watched from the root.
final autoBackupStartProvider = Provider<void>((ref) {
  final runner = AutoBackupRunner();
  var running = false;
  Future<void> check() async {
    final s = ref.read(settingsProvider);
    if (running || runner.failed || !s.autoBackup || !s.onboardingDone) return;
    running = true;
    final now = DateTime.now();
    final log = ref.read(activityLogProvider.notifier);
    void fail(Object e, StackTrace st) => fireAndLog(
      log.add(
        LogEntry(
          at: now,
          item: ActivityItem(
            kind: ActivityKind.backup,
            key: 'backup-${now.microsecondsSinceEpoch}',
            name: null,
            running: false,
            failed: true,
          ),
          detail: {'error': '$e'},
        ),
      ),
      'backup log entry',
    );
    try {
      final last = ref.read(backupLastAtProvider.notifier);
      final due = s.autoBackup && isBackupDue(ref.read(backupLastAtProvider), now);
      // Android: the folder is made only when a backup is really due.
      final folder = isAndroid
          ? await androidBackupFolder(create: due)
          : await ref.read(backupFolderProvider.future);
      // A due backup with nothing writable is an error in the Registro, not a silent skip.
      if (due) ref.read(autoBackupNoFolderProvider.notifier).set(folder.isEmpty);
      if (due && folder.isEmpty) throw const FileSystemException('no writable backup folder');
      await runner.run(
        service: await ref.read(backupServiceProvider.future),
        enabled: s.autoBackup,
        folder: folder,
        lastAt: ref.read(backupLastAtProvider),
        now: now,
        saveLastAt: last.set,
        onError: fail,
      );
    } on Object catch (e, st) {
      AppLog.w('automatic backup could not start', e, st);
      runner.fail();
      fail(e, st);
    } finally {
      running = false;
    }
  }

  final life = AppLifecycleListener(onResume: () => fireAndLog(check(), 'startup check'));
  ref.onDispose(life.dispose);
  fireAndLog(
    ref.read(startupSettledProvider.future).then((_) {
      if (ref.mounted) fireAndLog(check(), 'startup check');
    }),
    'after startup',
  );
});
