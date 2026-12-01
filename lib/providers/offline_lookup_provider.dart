import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/offline/offline_store.dart';

/// The Offline area as the player and «Scarica» see it (175.4); null until wired.
/// Wiring: offline_providers.dart (or main) overrides it with `ref.watch(offlineStoreProvider)`.
final offlineStoreLookupProvider = Provider<OfflineStore?>((ref) => null);
