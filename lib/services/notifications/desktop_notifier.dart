import 'dart:io' show Platform;

import 'package:dbus/dbus.dart';
import 'package:windows_notification/notification_message.dart';
import 'package:windows_notification/windows_notification.dart';

import '../../core/app_log.dart';

/// A system notification on the computer (D-874): Linux through D-Bus, Windows through toasts.
abstract class DesktopNotifier {
  /// Never throws: a missing daemon or a refusal is logged and forgotten.
  Future<void> show({required String title, required String body});
}

/// `org.freedesktop.Notifications.Notify` on the session bus.
class DbusNotifier implements DesktopNotifier {
  DbusNotifier({DBusClient? client}) : _client = client ?? DBusClient.session();

  final DBusClient _client;

  /// Many daemons read the summary and body as markup: titles come from feeds and peers.
  static String _plain(String t) => t.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

  @override
  Future<void> show({required String title, required String body}) async {
    try {
      await _client.callMethod(
        destination: 'org.freedesktop.Notifications',
        path: DBusObjectPath('/org/freedesktop/Notifications'),
        interface: 'org.freedesktop.Notifications',
        name: 'Notify',
        values: [
          const DBusString('FreeKmusic'),
          const DBusUint32(0),
          const DBusString('freekmusic'), // icon name, ignored when the theme has none
          DBusString(_plain(title)),
          DBusString(_plain(body)),
          DBusArray.string(const []),
          DBusDict.stringVariant(const {}),
          const DBusInt32(-1),
        ],
        replySignature: DBusSignature('u'),
      ).timeout(const Duration(seconds: 5)); // a hung daemon must not block the caller
    } on Object catch (e, st) {
      AppLog.w('desktop notification not shown', e, st);
    }
  }
}

/// Windows toast; unpackaged apps borrow an installed application id (see the plugin's README).
class WindowsToastNotifier implements DesktopNotifier {
  WindowsToastNotifier({WindowsNotification? plugin})
    : _plugin = plugin ?? WindowsNotification(applicationId: r'{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe');

  final WindowsNotification _plugin;
  var _n = 0;

  @override
  Future<void> show({required String title, required String body}) async {
    try {
      await _plugin.showNotificationPluginTemplate(
        NotificationMessage.fromPluginTemplate('freekmusic-${_n++}', title, body),
      );
    } on Object catch (e, st) {
      AppLog.w('desktop notification not shown', e, st);
    }
  }
}

/// The notifier of this computer, null on other systems (Android has its own).
DesktopNotifier? desktopNotifierForPlatform() {
  if (Platform.isLinux) return DbusNotifier();
  if (Platform.isWindows) return WindowsToastNotifier();
  return null;
}
