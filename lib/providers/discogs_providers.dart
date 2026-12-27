import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/fire_and_log.dart';
import '../services/online/catalog/discogs_client.dart';
import 'database_providers.dart';
import 'enrich_completer_providers.dart';
import 'online_providers.dart';

/// The stored key and whether Discogs refused it; null = none. Read again each time it is watched anew.
final discogsKeyStateProvider = FutureProvider.autoDispose((ref) => ref.watch(discogsKeyProvider).read());

/// «Prova la chiave» and «Rimuovi».
class DiscogsKeyOps {
  DiscogsKeyOps(this._ref);

  final Ref _ref;

  /// Checks [typed], or the stored key when nothing is typed, and keeps the answer. Null: nothing to check.
  Future<DiscogsCheck?> test(String typed) async {
    final store = _ref.read(discogsKeyProvider);
    final old = await store.read();
    final token = typed.trim().isEmpty ? old?.token : typed.trim();
    if (token == null) return null;
    final result = await _ref.read(discogsClientProvider).check(token);
    if (result == DiscogsCheck.unreachable) return result;
    // A refused typed key never replaces a working one.
    if (result == DiscogsCheck.refused && old != null && !old.refused && old.token != token) return result;
    await store.save(token, refused: result == DiscogsCheck.refused);
    if (result == DiscogsCheck.works && (old == null || old.refused || old.token != token)) {
      // The songs already done go through the genre part again, now with Discogs.
      await _ref.read(genrePickRepositoryProvider).reaskSongs();
      fireAndLog(_ref.read(enrichCompleterProvider.notifier).start(), 'genres after a new key');
    }
    _ref.invalidate(discogsKeyStateProvider);
    return result;
  }

  Future<void> remove() async {
    await _ref.read(discogsKeyProvider).remove();
    _ref.invalidate(discogsKeyStateProvider);
  }
}

final discogsKeyOpsProvider = Provider<DiscogsKeyOps>(DiscogsKeyOps.new);
