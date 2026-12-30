import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/l10n_for.dart';
import '../core/app_log.dart';
import '../core/platform.dart';
import '../l10n/app_localizations.dart';
import '../services/import/import_chain.dart';
import '../services/import/playlist_import_service.dart';
import '../services/online/ytdlp/download_queue.dart';
import 'import_labels.dart';
import '../core/text/format_utils.dart';
import '../services/notifications/desktop_notifier.dart';
import '../services/traits/traits_runner.dart';
import 'database_providers.dart';
import 'desktop_notifier_providers.dart';
import 'import_providers.dart';
import 'settings_providers.dart';
import 'traits_providers.dart';
import 'youtube_providers.dart';

/// What the notification that keeps the app alive says.
/// [measure]: it is the measuring of the songs, which «Pausa» then stops and which needs no Wi-Fi.
typedef BackgroundWork = ({String title, String text, int done, int total, String? pause, bool measure});

/// The import that runs (counted as a whole), else the downloads waiting or
/// running, else the [measure] of the songs; null when there is nothing to keep
/// the app alive for. While the engine [wait]s (rate limit, no network) the
/// notification says until when.
BackgroundWork? backgroundWork(
  AppLocalizations l, {
  required List<ImportProgress> imports,
  required List<DownloadItem> downloads,
  ImportWait? wait,
  MeasureProgress? measure,
}) {
  final running = imports.where((i) => !i.paused && i.done < i.total).firstOrNull;
  if (running != null) {
    final eta = running.eta;
    return (
      title: l.logImport(running.name),
      text: l.importNotificationText(running.saved, running.total) +
          (wait != null
              ? ', ${importWaitLabel(l, wait)}'
              : eta == null
                  ? ''
                  : ', ${etaLabel(l, eta)}'),
      done: running.done,
      total: running.total,
      pause: l.csvImportPause,
      measure: false,
    );
  }
  final active = downloads
      .where((d) =>
          d.status == DownloadStatus.queued ||
          d.status == DownloadStatus.downloading ||
          d.status == DownloadStatus.waitingRetry)
      .length;
  if (active == 0) {
    if (measure == null) return null;
    return (
      title: l.activityMeasure(measure.done, measure.total),
      text: l.measureNotificationText,
      done: measure.done,
      total: measure.total,
      pause: l.csvImportPause,
      measure: true,
    );
  }
  return (
    title: l.downloadsNotificationTitle,
    text: l.downloadsNotificationText(active),
    done: 0,
    total: 0,
    pause: null,
    measure: false,
  );
}

const _channel = MethodChannel('codecore/import');

/// Android: the foreground service and its notification follow what runs, at
/// most once a second; «Pausa» on it pauses what it shows (imports or
/// measuring); a finished import leaves a summary. Watched once, from the app root.
final importNotificationProvider = Provider<void>((ref) {
  AppLocalizations l10n() => l10nFor(ref.read(settingsProvider).language);
  if (!isAndroid) {
    // The computer (D-874): a single notice when an import ends; no service to keep alive.
    final desktop = ref.watch(desktopNotifierProvider);
    if (desktop == null) return;
    ref.listen<AsyncValue<ImportEvent>>(importEventsProvider, (_, e) {
      if (e.value?.kind == ImportEventKind.completed) _finished(ref, l10n(), e.value!.importId, desktop).ignore(); // logs its own errors
    });
    return;
  }
  BackgroundWork? shown;
  var asked = false;
  Timer? timer;
  // A measuring run worth a service: more than a small batch when it was first seen, shown to its end.
  var longMeasure = false;

  Future<void> push() async {
    final progress = ref.read(measureProgressProvider).value;
    if (!ref.read(traitsRunnerProvider).running) {
      longMeasure = false;
    } else if (progress != null && progress.total - progress.done > TraitsRunner.smallBatch) {
      longMeasure = true;
    }
    final work = backgroundWork(l10n(),
        imports: ref.read(importProgressProvider),
        downloads: ref.read(downloadsProvider),
        wait: ref.read(importWaitProvider).value,
        measure: longMeasure ? progress : null);
    if (work == shown) return;
    // Android 12+ refuses to start the service from the background: the resume tries again.
    final life = WidgetsBinding.instance.lifecycleState;
    if (shown == null && (work?.measure ?? false) && life != null && life != AppLifecycleState.resumed) return;
    if (work != null && !asked) {
      asked = true;
      // Without it the notification is hidden; the service runs anyway.
      try {
        await Permission.notification.request();
      } on Object catch (e, st) {
        AppLog.w('notification permission not asked', e, st);
      }
      // The dialog may have stayed open long: what runs now is looked at again.
      return push();
    }
    shown = work;
    try {
      if (work == null) {
        await _channel.invokeMethod<void>('stop');
        return;
      }
      await _channel.invokeMethod<void>('show', {
        'title': work.title,
        'text': work.text,
        'done': work.done,
        'total': work.total,
        'pause': work.pause,
        'wifi': !work.measure,
      });
    } on Object catch (e, st) {
      AppLog.w('import notification not updated', e, st);
    }
  }

  var sending = false, stale = false;

  // One at a time: a «show» still under way must not land after a later «stop».
  Future<void> send() async {
    timer = null;
    stale = true;
    if (sending) return;
    sending = true;
    while (stale) {
      stale = false;
      await push();
    }
    sending = false;
  }

  void schedule() => timer ??= Timer(const Duration(seconds: 1), () => unawaited(send()));

  ref.listen(importProgressProvider, (_, _) => schedule());
  ref.listen(downloadsProvider, (_, _) => schedule());
  ref.listen(importWaitProvider, (_, _) => schedule());
  ref.listen(traitsRunnerProvider, (_, _) => schedule());
  ref.listen(measureProgressProvider, (_, _) => schedule());
  final lifecycle = AppLifecycleListener(onResume: schedule);
  ref.listen<AsyncValue<ImportEvent>>(importEventsProvider, (_, e) {
    final event = e.value;
    if (event == null) return;
    if (event.kind == ImportEventKind.completed) {
      unawaited(_finished(ref, l10n(), event.importId, null));
    } else {
      // Stopped by itself: say so, the ongoing notification goes away.
      final why = importStopText(l10n(), event.kind);
      if (why != null) unawaited(_paused(ref, l10n(), event.importId, why));
    }
  });
  _channel.setMethodCallHandler((call) async {
    if (call.method != 'pause') return;
    if (shown?.measure ?? false) {
      ref.read(traitsRunnerProvider.notifier).pause();
      return;
    }
    final svc = ref.read(playlistImportServiceProvider);
    for (final p in ref.read(importProgressProvider)) {
      if (!p.paused) await svc.pauseChain(p.id);
    }
  });
  ref.onDispose(() {
    timer?.cancel();
    lifecycle.dispose();
    _channel.setMethodCallHandler(null);
  });
});

Future<void> _paused(Ref ref, AppLocalizations l, int importId, String why) async {
  try {
    final imp = await ref.read(importRepositoryProvider).get(importId);
    await _channel.invokeMethod<void>('finished', {
      'title': l.importPausedTitle(imp == null ? '' : importLabel(imp.sourceName)),
      'text': why,
    });
  } on Object catch (e, st) {
    AppLog.w('import pause notice not shown', e, st);
  }
}

Future<void> _finished(Ref ref, AppLocalizations l, int importId, DesktopNotifier? desktop) async {
  try {
    // From the database: the screens' providers may not be listening now.
    final blocks = await ref.read(playlistImportServiceProvider).chainOf(importId);
    final repo = ref.read(importRepositoryProvider);
    final counts = {for (final b in blocks) b.id: await repo.counts(b.id)};
    final p = ImportProgress.counted(blocks, (id) => counts[id] ?? const {});
    final title = l.logImport(p.name);
    final text = l.csvImportDone(p.done - p.review - p.missing - p.planned, p.review, p.missing);
    if (desktop != null) {
      await desktop.show(title: title, body: text);
      return;
    }
    await _channel.invokeMethod<void>('finished', {'title': title, 'text': text});
  } on Object catch (e, st) {
    AppLog.w('import summary not shown', e, st);
  }
}
