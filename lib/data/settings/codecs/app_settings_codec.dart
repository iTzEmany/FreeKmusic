import '../app_settings.dart';
import 'appearance_codec.dart';
import 'enrich_codec.dart';
import 'jam_codec.dart';
import 'library_codec.dart';
import 'offline_codec.dart';
import 'online_codec.dart';
import 'playback_codec.dart';
import 'settings_reader.dart';
import 'window_codec.dart';

/// [AppSettings] to and from the preferences, one codec per domain.
abstract final class AppSettingsCodec {
  static AppSettings read(SettingsReader r) {
    var s = const AppSettings();
    for (final read in [
      AppearanceCodec.read,
      PlaybackCodec.read,
      LibraryCodec.read,
      EnrichCodec.read,
      OnlineCodec.read,
      OfflineCodec.read,
      JamCodec.read,
      WindowCodec.read,
    ]) {
      s = read(r, s);
    }
    return s;
  }

  /// What [s] is in the preferences, by key: null = the key is absent.
  static Map<String, Object?> encode(AppSettings s) => {
    ...AppearanceCodec.encode(s),
    ...PlaybackCodec.encode(s),
    ...LibraryCodec.encode(s),
    ...EnrichCodec.encode(s),
    ...OnlineCodec.encode(s),
    ...OfflineCodec.encode(s),
    ...JamCodec.encode(s),
    ...WindowCodec.encode(s),
  };
}
