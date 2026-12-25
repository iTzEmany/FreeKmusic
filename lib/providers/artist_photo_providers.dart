import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/app_log.dart';
import '../core/app_support_dir.dart';
import '../core/artist_key.dart';
import '../core/constants.dart';
import '../core/network_kind.dart';
import '../data/settings/app_settings.dart';
import '../services/covers/artist_photo_service.dart';
import '../services/online/catalog/ytm_artist_resolver.dart';
import 'database_providers.dart';
import 'history_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart';
import 'releases_providers.dart';
import 'settings_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'ytm_catalog_providers.dart';

/// The network rule of the photos: the same as the enrichment's.
bool artistPhotosAllowed(AppSettings s, NetworkKind net) =>
    s.autoEnrich && net.online && (!net.metered || s.mobileEnrich);

/// Null in the lite build: nothing is ever asked.
final artistPhotoServiceProvider = Provider<ArtistPhotoService?>((ref) {
  if (!kEnableYoutube) return null;
  final service = ArtistPhotoService(
    covers: ref.watch(coverStoreProvider),
    web: ref.watch(webClientProvider),
    limiter: ref.watch(enrichLimiterProvider),
    search: (name) async => exactArtistPicture(
      ref.read(artistAliasRepositoryProvider),
      name,
      await ref
          .read(ytmCatalogProvider)
          .searchArtistsLive(name, ref.read(ytmLanguageProvider)),
    ),
    known: (name) async {
      final follow = ref.read(followRepositoryProvider);
      final key = matchKey(name);
      if (key.isEmpty) return null; // «!!!» and «†††» are not the same artist
      // Any age: an old address is still the artist's picture.
      final lookup = (await follow.lookups(maxAge: const Duration(days: 36500)))[key]?.thumbUrl;
      if (lookup != null) return lookup;
      final followed = [
        for (final a in await follow.all())
          if (!a.excluded && matchKey(a.name) == key) a,
      ];
      return followed.length == 1 ? followed.single.thumbUrl : null;
    },
    allowed: () async => artistPhotosAllowed(
      ref.read(settingsProvider),
      await ref.read(networkProbeProvider).current(),
    ),
    liveKeys: () => ref.read(statsQueriesProvider).artistKeys(),
    file: () async => File(p.join(await appSupportDir(), artistPhotosFileName)),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// A page watches this and calls `request` with its ranked artists; leaving the
/// page stops what is still queued, a network change asks again.
final artistPhotoVisitProvider = Provider.autoDispose<ArtistPhotoVisit?>(_visit);

/// Home's own visit, for the one artist it shows: its own cap, and Statistics
/// keeps closing its visit when left.
final homeArtistPhotoVisitProvider = Provider.autoDispose<ArtistPhotoVisit?>(_visit);

ArtistPhotoVisit? _visit(Ref ref) {
  final visit = ref.watch(artistPhotoServiceProvider)?.visit();
  if (visit == null) return null;
  final changes = ref.watch(networkProbeProvider).changes.listen(
    (_) => visit.retry().catchError((Object e, StackTrace st) => AppLog.w('artist photos retry failed', e, st)).ignore(),
  );
  ref.onDispose(() {
    changes.cancel().ignore();
    visit.close();
  });
  return visit;
}
