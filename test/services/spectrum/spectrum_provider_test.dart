import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppLifecycleState;

import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart' show trackRepositoryProvider;
import 'package:codecore/providers/import_providers.dart' show importedTrackProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/spectrum_providers.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:codecore/services/spectrum/spectrum_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/spectrum_support.dart';
import '../../support/temp_dir.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(playerBars: true);

  @override
  void update(AppSettings Function(AppSettings) change) => state = change(state);
}

class _Service implements SpectrumService {
  final done = Completer<SpectrumData?>();
  bool failed = false;

  @override
  bool hasFailed(int id) => failed;

  @override
  Future<SpectrumData?> request(t) => done.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repo implements TrackRepository {
  @override
  Future<Set<int>> allIds() async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('app.dart watches the warm-up', () {
    expect(File('lib/app.dart').readAsStringSync(), contains('ref.watch(spectrumWarmupProvider)'));
  });

  test('no analysis with the app hidden; it starts with the window just out of focus', () async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    void go(List<AppLifecycleState> states) => states.forEach(binding.handleAppLifecycleStateChanged);
    go([AppLifecycleState.resumed, AppLifecycleState.inactive, AppLifecycleState.hidden]);
    addTearDown(() => go([AppLifecycleState.inactive, AppLifecycleState.resumed]));
    final file = File('${tempDir().path}/1.mp3')..writeAsStringSync('x');
    final started = Completer<void>();
    final c = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        trackRepositoryProvider.overrideWithValue(_Repo()),
        spectrumAnalyzerProvider.overrideWithValue((_) async {
          started.complete();
          return spectrumSample;
        }),
      ],
    );
    addTearDown(c.dispose);
    final service = c.read(spectrumServiceProvider);
    final result = service.request(spectrumTrack(1, path: file.path));
    await service.stampOf(file.path);
    await pumpEventQueue();
    expect(started.isCompleted, isFalse);
    go([AppLifecycleState.inactive]);
    expect(await result, spectrumSample);
  });

  test('the provider updates when the analysis ends and is null with the switch off', () async {
    final service = _Service();
    final c = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        spectrumServiceProvider.overrideWithValue(service),
        importedTrackProvider.overrideWith((ref, id) => Stream.value(spectrumTrack(id))),
      ],
    );
    addTearDown(c.dispose);
    final ready = Completer<SpectrumData>();
    c.listen(spectrumProvider(1), (_, v) {
      if (v != null && !ready.isCompleted) ready.complete(v);
    });
    expect(c.read(spectrumProvider(1)), isNull);
    service.done.complete(spectrumSample);
    expect(await ready.future, spectrumSample);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(playerBars: false));
    expect(c.read(spectrumProvider(1)), isNull);
  });

  test('the state: running, then ready, failed or waiting; streams have none', () async {
    for (final (result, failed, expected) in [
      (spectrumSample, false, SpectrumStatus.ready),
      (null, true, SpectrumStatus.failed),
      (null, false, SpectrumStatus.waiting),
    ]) {
      final service = _Service()..failed = failed;
      final c = ProviderContainer(
        overrides: [
          settingsProvider.overrideWith(_Settings.new),
          spectrumServiceProvider.overrideWithValue(service),
          importedTrackProvider.overrideWith((ref, id) => Stream.value(spectrumTrack(id))),
        ],
      );
      final seen = <SpectrumStatus>[];
      final done = Completer<void>();
      c.listen(spectrumStatusProvider(1), (_, v) {
        seen.add(v);
        if (v == expected && !done.isCompleted) done.complete();
      }, fireImmediately: true);
      // The row arrives, then the analysis is asked for.
      await pumpEventQueue();
      expect(c.read(spectrumStatusProvider(1)), SpectrumStatus.running);
      service.done.complete(result);
      await done.future;
      expect(seen.last, expected);
      expect(c.read(spectrumStatusProvider(-1)), SpectrumStatus.notApplicable);
      c.dispose();
    }
  });

  test('an unsupported track has no analysis to wait for', () async {
    final c = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        spectrumServiceProvider.overrideWithValue(_Service()..done.complete(null)),
        importedTrackProvider.overrideWith((ref, id) => Stream.value(spectrumTrack(id, durationMs: 31 * 60 * 1000))),
      ],
    );
    addTearDown(c.dispose);
    c.listen(spectrumStatusProvider(1), (_, _) {});
    await pumpEventQueue();
    expect(c.read(spectrumStatusProvider(1)), SpectrumStatus.notApplicable);
  });
}

