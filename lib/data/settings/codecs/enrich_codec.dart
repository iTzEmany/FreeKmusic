import '../../../core/match_thresholds.dart';
import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Metadata sources, lyrics, tag writing and the CSV import thresholds.
abstract final class EnrichCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    autoEnrich: r.get<bool>(PrefKeys.autoEnrich) ?? true,
    autoLyrics: r.get<bool>(PrefKeys.autoLyrics) ?? true,
    deezerMeta: r.get<bool>(PrefKeys.deezerMeta) ?? true,
    acoustId: r.get<bool>(PrefKeys.acoustId) ?? true,
    creditsDetails: r.get<bool>(PrefKeys.creditsDetails) ?? true,
    romanization: r.get<bool>(PrefKeys.romanization) ?? true,
    autoCuriosities: r.get<bool>(PrefKeys.autoCuriosities) ?? true,
    importThresholds: MatchThresholds(
      sure: r.get<double>(PrefKeys.importSureThreshold) ?? const MatchThresholds().sure,
      review: r.get<double>(PrefKeys.importReviewThreshold) ?? const MatchThresholds().review,
    ),
    writeTagsToFiles: r.get<bool>(PrefKeys.writeTagsToFiles) ?? false,
    tagsAlsoInFile: r.get<bool>(PrefKeys.tagsAlsoInFile) ?? true,
    writeTagsAfterDownload: r.get<bool>(PrefKeys.writeTagsAfterDownload) ?? true,
  );

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.autoEnrich: s.autoEnrich,
    PrefKeys.autoLyrics: s.autoLyrics,
    PrefKeys.deezerMeta: s.deezerMeta,
    PrefKeys.acoustId: s.acoustId,
    PrefKeys.creditsDetails: s.creditsDetails,
    PrefKeys.romanization: s.romanization,
    PrefKeys.autoCuriosities: s.autoCuriosities,
    PrefKeys.importSureThreshold: s.importThresholds.sure,
    PrefKeys.importReviewThreshold: s.importThresholds.review,
    PrefKeys.writeTagsToFiles: s.writeTagsToFiles,
    PrefKeys.tagsAlsoInFile: s.tagsAlsoInFile,
    PrefKeys.writeTagsAfterDownload: s.writeTagsAfterDownload,
  };
}
