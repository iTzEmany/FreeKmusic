import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/offline/offline_store.dart';
import 'offline_providers.dart';

/// The Offline area as the player and «Scarica» see it (175.4); null only when the store cannot be built.
final offlineStoreLookupProvider = Provider<OfflineStore?>((ref) => ref.watch(offlineStoreProvider));
