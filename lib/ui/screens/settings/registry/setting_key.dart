import 'package:flutter/widgets.dart';

/// Marks a settings row with its id (the one of `impostazioni.md`): search scrolls to it.
Widget setting(String id, Widget child) => KeyedSubtree(key: ValueKey('setting-$id'), child: child);

/// The pages of the settings. Here, and not in the registry, so that the screens can name them
/// without importing every tile (the import cycle of the ratchet).
enum SettingsPage {
  appearance,
  playback,
  library,
  daylist,
  online,
  network,
  backup,
  advanced,
  shortcuts, // desktop only
}
