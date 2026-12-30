// The Android side of `importNotificationProvider` on a fake channel: when the service starts and what it shows.
import 'dart:async';
import 'dart:ui';

import 'package:codecore/core/platform.dart';
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/providers/import_notification_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/traits_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings();
}

class _Downloads extends DownloadsNotifier {
  @override
  List<DownloadItem> build() => const [];
}

class _Runner extends TraitsRunnerNotifier {
  var paused = 0;

  @override
  TraitsRunnerState build() => (running: false, manual: false, paused: false, waiting: false);

  void run(bool running) => state = (running: running, manual: false, paused: false, waiting: false);

  @override
  void pause() => paused++;
}

class _Imports extends Notifier<List<ImportProgress>> {
  @override
  List<ImportProgress> build() => const [];

  void set(List<ImportProgress> v) => state = v;
}

class _Service extends Fake implements PlaylistImportService {
  final paused = <int>[];

  @override
  Future<void> pauseChain(int importId) async => paused.add(importId);
}

const _import = ImportProgress(
  id: 26,
  playlistId: 4,
  name: 'Liked Songs',
  total: 100,
  done: 10,
  saved: 10,
  review: 0,
  missing: 0,
  paused: false,
);

const _channel = MethodChannel('codecore/import');
const _permissions = MethodChannel('flutter.baseflow.com/permissions/methods');

class _Rig {
  _Rig(this.t) {
    debugIsAndroidOverride = true;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (c) async {
      calls.add(c);
      return null;
    });
    messenger.setMockMethodCallHandler(_permissions, (c) async {
      await permission?.future;
      return {17: 1};
    });
    container = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        downloadsProvider.overrideWith(_Downloads.new),
        traitsRunnerProvider.overrideWith(() => runner),
        measureProgressProvider.overrideWith((ref) => progress.stream),
        importProgressProvider.overrideWith((ref) => ref.watch(imports)),
        importWaitProvider.overrideWith((ref) => const Stream.empty()),
        importEventsProvider.overrideWith((ref) => const Stream.empty()),
        playlistImportServiceProvider.overrideWithValue(service),
      ],
    );
    container.listen(importNotificationProvider, (_, _) {});
  }

  final WidgetTester t;
  final calls = <MethodCall>[];
  final runner = _Runner();
  final service = _Service();
  final imports = NotifierProvider<_Imports, List<ImportProgress>>(_Imports.new);
  final progress = StreamController<MeasureProgress>.broadcast();
  late final ProviderContainer container;
  Completer<void>? permission;

  List<String> get methods => [for (final c in calls) c.method];
  Map<Object?, Object?> get last => calls.last.arguments as Map<Object?, Object?>;

  Future<void> settle() async {
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pump();
  }

  Future<void> measure(int done, int total, {bool running = true}) async {
    runner.run(running);
    await t.pump();
    progress.add((done: done, total: total, unsupported: 0, unreadable: 0));
    await settle();
  }

  Future<void> pressPause() async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(const MethodCall('pause')),
      (_) {},
    );
  }

  void end() {
    container.dispose();
    unawaited(progress.close());
    debugIsAndroidOverride = null;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_permissions, null);
  }
}

void main() {
  testWidgets('measuring: a service only past a small batch, kept to the end, no Wi-Fi', (t) async {
    final r = _Rig(t);
    await r.measure(0, 20);
    expect(r.calls, isEmpty);
    await r.measure(0, 40);
    expect(r.methods, ['show']);
    expect((r.last['wifi'], r.last['done']), (false, 0));
    await r.measure(35, 40);
    expect((r.methods.last, r.last['done']), ('show', 35), reason: '5 left, still the same run');
    await r.measure(40, 40, running: false);
    expect(r.methods.last, 'stop');
    r.end();
  });

  testWidgets('in the background the service is not started for measuring, the resume does', (t) async {
    final r = _Rig(t);
    void life(List<AppLifecycleState> states) => states.forEach(t.binding.handleAppLifecycleStateChanged);
    life([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
    await r.measure(0, 40);
    expect(r.calls, isEmpty);
    life([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await r.settle();
    expect(r.methods, ['show']);
    r.end();
  });

  testWidgets('import then measure with no stop between; «Pausa» stops what is shown', (t) async {
    final r = _Rig(t);
    await r.measure(0, 40);
    r.container.read(r.imports.notifier).set([_import]);
    await r.settle();
    expect(r.last['wifi'], true);
    await r.pressPause();
    expect(r.service.paused, [26]);
    expect(r.runner.paused, 0);
    r.container.read(r.imports.notifier).set(const []);
    await r.settle();
    expect(r.methods, ['show', 'show', 'show']);
    expect(r.last['wifi'], false);
    await r.pressPause();
    expect(r.runner.paused, 1);
    r.end();
  });

  testWidgets('stopped while the permission dialog is open: no service left running', (t) async {
    final r = _Rig(t)..permission = Completer<void>();
    await r.measure(0, 40);
    expect(r.calls, isEmpty);
    await r.measure(0, 40, running: false);
    r.permission!.complete();
    await r.settle();
    expect(r.calls, isEmpty);
    r.end();
  });
}
