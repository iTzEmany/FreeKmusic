import 'dart:io' show Platform;

import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// On by default on Windows, off on Linux (GNOME shows the tray only with the AppIndicator extension).
bool closeToTrayDefault({bool? windows}) => windows ?? Platform.isWindows;

/// Desktop window behavior: «Chiudi nella barra di sistema» (D-729), device-bound.
abstract final class WindowCodec {
  static AppSettings read(SettingsReader r, AppSettings a) =>
      a.copyWith(closeToTray: r.get<bool>(PrefKeys.closeToTray) ?? closeToTrayDefault());

  static Map<String, Object?> encode(AppSettings s) => {PrefKeys.closeToTray: s.closeToTray};
}
