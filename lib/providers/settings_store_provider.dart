import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings/settings_store.dart';

/// Overridden in `main` (and in tests) with an opened store.
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError('settingsStoreProvider not overridden'),
);
