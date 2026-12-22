import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show Track;
import '../services/online/catalog/curiosity_service.dart';
import 'cache_for.dart';
import 'online_providers.dart';
import 'settings_providers.dart';

export '../services/online/catalog/curiosity_service.dart' show CuriosityOutcome;

/// The curiosity search of one track (by id): loading while it runs, then how it
/// went (null before the first search). The results are saved in the DB here.
class CuriosityNotifier extends AsyncNotifier<CuriosityOutcome?> {
  CuriosityNotifier(this.trackId);

  final int trackId;

  @override
  CuriosityOutcome? build() {
    ref.cacheFor(kFamilyCache);
    return null;
  }

  /// A throw ends as an error state and reaches the caller, which logs it.
  Future<CuriosityOutcome> fetch(Track t) async {
    // Alive while fetching, listened or not: a tab change keeps the search.
    final link = ref.keepAlive();
    state = const AsyncLoading();
    try {
      final out = await ref
          .read(curiosityServiceProvider)
          .fetch(t, ref.read(settingsProvider).language);
      if (ref.mounted) state = AsyncData(out);
      return out;
    } on Object catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
      rethrow;
    } finally {
      link.close();
    }
  }
}

final curiosityProvider = AsyncNotifierProvider.autoDispose
    .family<CuriosityNotifier, CuriosityOutcome?, int>(CuriosityNotifier.new);
