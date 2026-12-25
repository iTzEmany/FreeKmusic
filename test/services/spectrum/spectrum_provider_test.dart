import 'dart:async';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/import_providers.dart' show importedTrackProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/spectrum_providers.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:codecore/services/spectrum/spectrum_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/spectrum_support.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(playerBars: true);

  @override
  void update(AppSettings Function(AppSettings) change) => state = change(state);
}

class _Service implements SpectrumService {
  final done = Completer<SpectrumData?>();

  @override
  Future<SpectrumData?> request(t) => done.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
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
}
