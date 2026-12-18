import 'package:codecore/core/audio/audio_prefs.dart';
import 'package:codecore/data/settings/codecs/app_settings_codec.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/data/settings/pref_keys.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/equalizer.dart';
import 'package:flutter_test/flutter_test.dart';

// Characterization of the saved equalizer preset (phase 230.7): phase 237 changes
// the presets (F-1520). Today the preset is saved by name under `eqPreset.<output>`
// (FE-049: `speaker` and `headphones`) and an unknown name reads as `flat`.

AppSettings _read(Map<String, Object> prefs) => SettingsStore.withStore(MemoryKeyValueStore(prefs)).readSettings();

void main() {
  test('the five current names are read back, for each output', () {
    const old = ['flat', 'bass', 'voice', 'treble', 'custom'];
    expect(EqPreset.values.map((p) => p.name), containsAll(old));
    for (final p in EqPreset.values) {
      final s = _read({'${PrefKeys.eqPresetPrefix}speaker': p.name, '${PrefKeys.eqPresetPrefix}headphones': p.name});
      expect(s.eqSpeaker.preset, p);
      expect(s.eqHeadphones.preset, p);
    }
  });

  test('an unknown or wrongly typed name falls back to flat', () {
    expect(_read({}).eqSpeaker.preset, EqPreset.flat);
    expect(_read({'${PrefKeys.eqPresetPrefix}speaker': 'polka'}).eqSpeaker.preset, EqPreset.flat);
    expect(_read({'${PrefKeys.eqPresetPrefix}headphones': 3}).eqHeadphones.preset, EqPreset.flat);
  });

  test('a value saved per output stays valid and the outputs are independent', () {
    final s = _read({
      '${PrefKeys.eqPresetPrefix}speaker': 'bass',
      '${PrefKeys.eqPresetPrefix}headphones': 'custom',
      '${PrefKeys.eqGainsPrefix}headphones': ['1.5', '-2.0', 'x', '3.0'],
    });
    expect(s.eqSpeaker.preset, EqPreset.bass);
    expect(s.eqHeadphones.preset, EqPreset.custom);
    expect(s.eqHeadphones.custom, [1.5, -2.0, 3.0]);
    final saved = AppSettingsCodec.encode(s);
    expect(saved['${PrefKeys.eqPresetPrefix}speaker'], 'bass');
    expect(saved['${PrefKeys.eqPresetPrefix}headphones'], 'custom');
    expect(saved['${PrefKeys.eqGainsPrefix}headphones'], ['1.5', '-2.0', '3.0']);
  });

  const five = [60.0, 230.0, 910.0, 3600.0, 14000.0];
  const ten = [31.0, 62.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0, 16000.0];
  // Interpolated along the log of the frequency: compared with a tolerance (libm differs per OS).
  const expected5 = <EqPreset, List<double>>{
    EqPreset.flat: [0.0, 0.0, 0.0, 0.0, 0.0],
    EqPreset.bass: [5.047305714778357, 2.240588467435422, 0.13606154957602823, 0.0, 0.0],
    EqPreset.voice: [-2.0, -0.12029423371771109, 2.863938450423972, 2.1520030934450505, -0.807354922057604],
    EqPreset.treble: [0.0, 0.0, 0.8639384504239718, 3.6959938131098986, 5.807354922057604],
    EqPreset.custom: [0.0, 0.0, 0.0, 0.0, 0.0],
  };
  const expected10 = <EqPreset, List<double>>{
    EqPreset.flat: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    EqPreset.bass: [6.0, 5.0, 4.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    EqPreset.voice: [-2.0, -2.0, -1.0, 0.0, 2.0, 3.0, 3.0, 2.0, 0.0, -1.0],
    EqPreset.treble: [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.0, 4.0, 5.0, 6.0],
    EqPreset.custom: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  };

  void expectGains(Map<EqPreset, List<double>> actual, Map<EqPreset, List<double>> want) {
    for (final p in want.keys) {
      expect(actual[p], [for (final g in want[p]!) closeTo(g, 1e-9)], reason: p.name);
    }
  }

  test('presetGains on 5 bands', () {
    expectGains({for (final p in expected5.keys) p: presetGains(p, five)}, expected5);
  });

  test('presetGains on 10 bands', () {
    expectGains({for (final p in expected10.keys) p: presetGains(p, ten)}, expected10);
  });
}
