import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/device_inventory_repository.dart';
import 'database_providers.dart';

final deviceInventoryRepositoryProvider = Provider<DeviceInventoryRepository>(
  (ref) => DeviceInventoryRepository(ref.watch(databaseProvider)),
);

/// What is known of my other devices' libraries (name, last sync), kept up to date: for the «su» filter.
final deviceInventoriesProvider = StreamProvider<List<InventoryDevice>>(
  (ref) => ref.watch(deviceInventoryRepositoryProvider).watchDevices(),
);
