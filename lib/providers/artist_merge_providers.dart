import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/repositories/artist_alias_repository.dart'
    show ArtistAliasRepository;
import '../data/repositories/follow_repository.dart' show ArtistProfile;
import '../services/online/net/budgeted_call.dart';
import '../core/online/ytm_artist.dart';
import '../services/online/catalog/ytm_artist_resolver.dart'
    show YtmArtistPick, artistNameKeys, pickYtmArtistWithAliases;
import 'database_providers.dart';
import 'releases_providers.dart' show followRepositoryProvider;
import 'smart_search_providers.dart';
import 'ytm_catalog_providers.dart';
import '../core/artist_key.dart';

export 'database_providers.dart' show artistAliasRepositoryProvider;

/// The group of [id] (main profile first, then aliases); follows merges and splits.
final artistGroupProvider = StreamProvider.autoDispose
    .family<List<String>, String>((ref, id) async* {
      final repo = ref.watch(artistAliasRepositoryProvider);
      // The drift watch emits at once, so no first read of its own.
      await for (final _ in repo.watchAliases()) {
        yield await repo.groupOf(id);
      }
    });

/// Every merged group (main first, then its aliases), for the settings page.
final mergedGroupsProvider = StreamProvider.autoDispose<List<List<String>>>(
  (ref) => ref.watch(artistAliasRepositoryProvider).watchAliases().map((m) {
    final groups = <String, List<String>>{};
    for (final e in m.entries) {
      groups.putIfAbsent(e.value, () => [e.value]).add(e.key);
    }
    return groups.values.toList();
  }),
);

/// Name, picture and followed flag by `UC…` id known locally (followed artists, lookups): for the lists of profiles.
final artistProfilesProvider = StreamProvider.autoDispose<Map<String, ArtistProfile>>(
  (ref) => ref.watch(followRepositoryProvider).watchProfiles(),
);

/// When each merged alias joined its group (ms), by alias id.
final mergedAtProvider = StreamProvider.autoDispose<Map<String, int>>(
  (ref) => ref.watch(artistAliasRepositoryProvider).watchMergedAt(),
);

/// The pairs the user marked «diversi».
final notSamePairsProvider = StreamProvider.autoDispose<List<(String, String)>>(
  (ref) => ref.watch(artistAliasRepositoryProvider).watchNotSame(),
);

/// Bumped after a merge or a «diversi» mark so the suggestions are asked again.
class ArtistMergeEpoch extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final artistMergeEpochProvider = NotifierProvider<ArtistMergeEpoch, int>(
  ArtistMergeEpoch.new,
);

/// Changes of the groups for the UI; each bumps the epoch so suggestions are asked again.
class ArtistMergeOps {
  ArtistMergeOps(this._ref);

  final Ref _ref;

  ArtistAliasRepository get _repo => _ref.read(artistAliasRepositoryProvider);
  ArtistMergeEpoch get _epoch => _ref.read(artistMergeEpochProvider.notifier);

  /// Takes [id] out of its group, «diverso» from the rest; returns the group as it was.
  Future<List<String>> separate(String id) async {
    final group = await _repo.separate(id);
    _epoch.bump();
    return group;
  }

  Future<void> rejoin(List<String> group, String id) async {
    await _repo.rejoin(group, id);
    _epoch.bump();
  }

  Future<void> dissolve(String id) async {
    await _repo.dissolve(id);
    _epoch.bump();
  }

  Future<void> merge(String a, String b) async {
    await _repo.merge(a, b);
    _epoch.bump();
  }

  Future<void> markNotSame(String a, String b) async {
    await _repo.markNotSame(a, b);
    _epoch.bump();
  }

  /// [pickYtmArtistWithAliases] with the groups of the database.
  Future<YtmArtistPick> pick(String name, List<YtmArtistRef> found) =>
      pickYtmArtistWithAliases(_repo, name, found);

  Future<void> unmarkNotSame(String a, String b) async {
    await _repo.unmarkNotSame(a, b);
    _epoch.bump();
  }
}

final artistMergeOpsProvider = Provider<ArtistMergeOps>(ArtistMergeOps.new);

/// Artist search for the suggestions, cached by name for the session; null when over budget.
final artistMergeSearchProvider =
    Provider<Future<List<YtmArtistRef>>? Function(String)>((ref) {
      final cache = <String, Future<List<YtmArtistRef>>>{};
      return (name) {
        final key = matchKey(name);
        final hit = cache[key];
        if (hit != null) return hit;
        // Same budget and 429 pause as the search rows (D-425).
        final call = budgetedYtm(
          ref.read(sourceCooldownProvider),
          ref.read(searchRowsLimiterProvider),
          () => ref
              .read(ytmCatalogProvider)
              .searchArtists(name, ref.read(ytmLanguageProvider)),
        );
        if (call == null) return null;
        return cache[key] = call.catchError((Object e, StackTrace st) {
          cache.remove(key);
          AppLog.w('Artist merge search failed', e, st);
          return <YtmArtistRef>[];
        });
      };
    });

/// Another YouTube Music profile with the same name as [id]/[name], not yet in its
/// group and not marked «diversi»; null when there is none.
final artistMergeSuggestionProvider = FutureProvider.autoDispose
    .family<YtmArtistRef?, ({String id, String name})>((ref, a) async {
      ref.watch(artistMergeEpochProvider);
      try {
        // Watching the group asks again after a merge or a split; a «diversi» mark needs the epoch.
        final group = await ref.watch(artistGroupProvider(a.id).future);
        final found = await ref.read(artistMergeSearchProvider)(a.name);
        if (found == null) return null;
        final repo = ref.read(artistAliasRepositoryProvider);
        final keys = artistNameKeys(a.name);
        for (final c in found) {
          if (c.id == a.id ||
              group.contains(c.id) ||
              !keys.contains(matchKey(c.name))) {
            continue;
          }
          // D-414: a «diversi» pair holds for any member of either group.
          final theirs = await repo.groupOf(c.id);
          if (await _anyNotSame(repo, group, theirs)) continue;
          return c;
        }
      } catch (e, st) {
        AppLog.w('Artist merge suggestion failed', e, st);
      }
      return null;
    });

Future<bool> _anyNotSame(
  ArtistAliasRepository repo,
  List<String> xs,
  List<String> ys,
) async {
  for (final x in xs) {
    for (final y in ys) {
      if (await repo.isNotSame(x, y)) return true;
    }
  }
  return false;
}
