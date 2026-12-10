import '../../../core/audio/audio_prefs.dart';
import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Playback behavior: speed, equalizer, karaoke, transitions, Shuffle+.
abstract final class PlaybackCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    pauseOnZeroVolume: r.get<bool>(PrefKeys.pauseOnZeroVolume) ?? false,
    normalizeVolume: r.get<bool>(PrefKeys.normalizeVolume) ?? false,
    playbackSpeed: r.get<double>(PrefKeys.playbackSpeed) ?? 1.0,
    eqEnabled: r.get<bool>(PrefKeys.eqEnabled) ?? false,
    karaokeOn: r.get<bool>(PrefKeys.karaokeOn) ?? false,
    showKaraoke: r.get<bool>(PrefKeys.showKaraoke) ?? true,
    karaokeLevel: r.get<double>(PrefKeys.karaokeLevel) ?? 0.2,
    eqSpeaker: _readEq(r, 'speaker'),
    eqHeadphones: _readEq(r, 'headphones'),
    transition: r.enumOf(TransitionMode.values, PrefKeys.transition, TransitionMode.normal),
    crossfadeSeconds: r.get<int>(PrefKeys.crossfadeSeconds) ?? 6,
    crossfadePlainInAlbum: r.get<bool>(PrefKeys.crossfadePlainInAlbum) ?? true,
    shufflePlus: r.get<bool>(PrefKeys.shufflePlus) ?? false,
    shufflePlusEvery: r.get<int>(PrefKeys.shufflePlusEvery) ?? 4,
  );

  static EqProfile _readEq(SettingsReader r, String profile) => EqProfile(
    preset: r.enumOf(EqPreset.values, '${PrefKeys.eqPresetPrefix}$profile', EqPreset.flat),
    custom: [
      for (final g in r.get<List<String>>('${PrefKeys.eqGainsPrefix}$profile') ?? const [])
        ?double.tryParse(g),
    ],
  );

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.pauseOnZeroVolume: s.pauseOnZeroVolume,
    PrefKeys.normalizeVolume: s.normalizeVolume,
    PrefKeys.playbackSpeed: s.playbackSpeed,
    PrefKeys.eqEnabled: s.eqEnabled,
    PrefKeys.karaokeOn: s.karaokeOn,
    PrefKeys.showKaraoke: s.showKaraoke,
    PrefKeys.karaokeLevel: s.karaokeLevel,
    for (final (name, p) in [('speaker', s.eqSpeaker), ('headphones', s.eqHeadphones)]) ...{
      '${PrefKeys.eqPresetPrefix}$name': p.preset.name,
      '${PrefKeys.eqGainsPrefix}$name': [for (final g in p.custom) '$g'],
    },
    PrefKeys.transition: s.transition.name,
    PrefKeys.crossfadeSeconds: s.crossfadeSeconds,
    PrefKeys.crossfadePlainInAlbum: s.crossfadePlainInAlbum,
    PrefKeys.shufflePlus: s.shufflePlus,
    PrefKeys.shufflePlusEvery: s.shufflePlusEvery,
  };
}
