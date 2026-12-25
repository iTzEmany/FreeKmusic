import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/rules/rule_parser.dart' show hasOperators;
import '../core/app_log.dart';
import '../core/online/credits.dart';
import '../data/repositories/enrich_parts.dart';
import 'cache_for.dart';
import 'library_providers.dart';
import 'online_providers.dart';

typedef TrackCreditsData = ({List<TrackCredit> credits, TrackDetails? details});

/// Credits and details of one track, read on their own (not from the `tracks`
/// streams); emits again when credits arrive in the background.
final trackCreditsProvider = StreamProvider.autoDispose
    .family<TrackCreditsData, int>(
      (ref, trackId) =>
          ref.watch(creditsRepositoryProvider).watchPortableOf(trackId),
    );

/// Tracks found only through a credit; not for operators.
final searchCreditedProvider = FutureProvider.autoDispose
    .family<List<Track>, String>((ref, query) async {
      final text = query.trim();
      if (text.isEmpty || hasOperators(text)) return const [];
      final found = ref.watch(searchTracksProvider(query)).value ?? const <Track>[];
      final r = await ref
          .watch(creditsRepositoryProvider)
          .creditedTracks(
            creditNameKey(text),
            prefix: true,
            exclude: {for (final t in found) t.id},
            limit: 20,
          );
      return [for (final e in r) e.track];
    });

/// Tracks where the artist is only credited (producer, author...), by role.
final artistCreditedProvider = StreamProvider.autoDispose
    .family<List<({String role, Track track})>, String>(
      (ref, name) => ref
          .watch(creditsRepositoryProvider)
          .watchCreditedTracks(creditNameKey(name)),
    );

/// How the manual «Aggiorna» of the credits stands.
enum CreditsRefresh { idle, busy, failed }

/// Credits and curiosities of one track (by id) asked again. It outlives the
/// panel that started it: a tab change neither loses nor repeats it.
class CreditsRefreshNotifier extends Notifier<CreditsRefresh> {
  CreditsRefreshNotifier(this.trackId);

  final int trackId;

  @override
  CreditsRefresh build() {
    ref.cacheFor(kFamilyCache);
    return CreditsRefresh.idle;
  }

  Future<void> refresh() async {
    if (state == CreditsRefresh.busy) return;
    final link = ref.keepAlive();
    state = CreditsRefresh.busy;
    var next = CreditsRefresh.failed;
    try {
      final out = await ref.read(enrichEngineProvider).completeOne(trackId, {
        EnrichPart.credits,
        EnrichPart.curio, // the switch is for the automatic search only
      }, force: true);
      final o = out[EnrichPart.credits];
      if (o != PartOutcome.failed && o != PartOutcome.limited) next = CreditsRefresh.idle;
    } on Object catch (e, st) {
      AppLog.w('credits refresh failed', e, st);
    } finally {
      link.close();
    }
    if (ref.mounted) state = next;
  }
}

final creditsRefreshProvider = NotifierProvider.autoDispose
    .family<CreditsRefreshNotifier, CreditsRefresh, int>(CreditsRefreshNotifier.new);
