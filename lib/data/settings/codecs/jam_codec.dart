import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Device-to-device settings: LAN receive, Jam latency, the name shown to others.
abstract final class JamCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    deviceName: r.get<String>(PrefKeys.deviceName),
    receiveFromLan: r.get<bool>(PrefKeys.receiveFromLan) ?? false,
    jamLatencyMs: r.get<int>(PrefKeys.jamLatencyMs) ?? 0,
  );

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.receiveFromLan: s.receiveFromLan,
    PrefKeys.jamLatencyMs: s.jamLatencyMs,
    PrefKeys.deviceName: s.deviceName == null || s.deviceName!.isEmpty ? null : s.deviceName,
  };
}
