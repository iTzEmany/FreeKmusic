import '../../../core/constants.dart' show kEnableYoutube;
import '../../../core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Streaming, downloads, mobile data and radio/charts.
abstract final class OnlineCodec {
  /// A value this version does not know (a newer one wrote it) makes the pair read as «Originale»;
  /// it stays stored until the user picks a choice.
  static (DownloadFormat, AudioQuality) _downloadPair(SettingsReader r) {
    final format = r.get<String>(PrefKeys.downloadFormat), quality = r.get<String>(PrefKeys.downloadQuality);
    if ((format != null && !DownloadFormat.values.asNameMap().containsKey(format)) ||
        (quality != null && !AudioQuality.values.asNameMap().containsKey(quality))) {
      return (DownloadFormat.original, AudioQuality.high);
    }
    return (
      r.enumOf(DownloadFormat.values, PrefKeys.downloadFormat, DownloadFormat.m4a),
      r.enumOf(AudioQuality.values, PrefKeys.downloadQuality, AudioQuality.high),
    );
  }

  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    downloadParallel: r.get<int>(PrefKeys.downloadParallel) ?? 2,
    downloadRateLimitKBps: r.get<int>(PrefKeys.downloadRateLimitKBps) ?? 0,
    streamCacheMb: r.get<int>(PrefKeys.streamCacheMb) ?? 1024,
    // Absent = streaming first (D-665); the lite build has no streaming, whatever was stored (a restored backup).
    storageMode: !kEnableYoutube
        ? StorageMode.device
        : r.enumOf(StorageMode.values, PrefKeys.storageMode, kDefaultStorageMode),
    backgroundEnrich: r.get<bool>(PrefKeys.backgroundEnrich) ?? true,
    mobileData: r.get<bool>(PrefKeys.mobileData) ?? false,
    mobileDataPrefetch: r.get<bool>(PrefKeys.mobileDataPrefetch) ?? true,
    mobileDataEnrich: r.get<bool>(PrefKeys.mobileDataEnrich) ?? false,
    mobileDataSuggestions: r.get<bool>(PrefKeys.mobileDataSuggestions) ?? false,
    mobileDataReleases: r.get<bool>(PrefKeys.mobileDataReleases) ?? true,
    // The old «downloadOriginal» switch is not read: MP3 was only ever the
    // default, so everyone moves to M4A.
    downloadFormat: _downloadPair(r).$1,
    downloadQuality: _downloadPair(r).$2,
    streamQuality: r.enumOf(AudioQuality.values, PrefKeys.streamQuality, AudioQuality.high),
    radioCountry: r.get<String>(PrefKeys.radioCountry) ?? '',
    radioRegion: r.get<String>(PrefKeys.radioRegion) ?? '',
    chartCountry: r.get<String>(PrefKeys.chartCountry) ?? '',
    podcastChartCountry: r.get<String>(PrefKeys.podcastChartCountry) ?? '',
    radioOnlyCountry: r.get<bool>(PrefKeys.radioOnlyCountry) ?? false,
  );

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.downloadParallel: s.downloadParallel,
    PrefKeys.downloadRateLimitKBps: s.downloadRateLimitKBps,
    PrefKeys.downloadFormat: s.downloadFormat.name,
    PrefKeys.downloadQuality: s.downloadQuality.name,
    PrefKeys.streamQuality: s.streamQuality.name,
    PrefKeys.streamCacheMb: s.streamCacheMb,
    PrefKeys.storageMode: s.storageMode.name,
    PrefKeys.backgroundEnrich: s.backgroundEnrich,
    PrefKeys.mobileData: s.mobileData,
    PrefKeys.mobileDataPrefetch: s.mobileDataPrefetch,
    PrefKeys.mobileDataEnrich: s.mobileDataEnrich,
    PrefKeys.mobileDataSuggestions: s.mobileDataSuggestions,
    PrefKeys.mobileDataReleases: s.mobileDataReleases,
    PrefKeys.radioCountry: s.radioCountry,
    PrefKeys.radioRegion: s.radioRegion,
    PrefKeys.chartCountry: s.chartCountry,
    PrefKeys.podcastChartCountry: s.podcastChartCountry,
    PrefKeys.radioOnlyCountry: s.radioOnlyCountry,
  };
}
