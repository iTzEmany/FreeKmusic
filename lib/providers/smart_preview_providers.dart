import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart';
import '../data/repositories/smart_playlist_repository.dart';
import '../data/repositories/track_repository.dart';
import '../data/rules/rule_parser.dart';
import 'database_providers.dart';
import 'smart_playlist_providers.dart';

/// What the editor previews. [cards] are the canonical rules of the cards, one per line, only
/// for an «Almeno una» rule of 2+ cards (empty otherwise); a String so the key compares by value.
typedef SmartPreviewKey = ({String rules, SmartSort sort, int? limit, String cards});

/// The first 30 tracks of a rule in the order and limit of the playlist (D-397: the playlist
/// itself is untouched). Debounced like [liveRuleCountProvider]: a request replaced before the
/// delay ends never runs.
final smartPreviewProvider = FutureProvider.autoDispose.family<List<RulePreviewRow>, SmartPreviewKey>((ref, k) async {
  var gone = false;
  ref.onDispose(() => gone = true);
  await Future<void>.delayed(kInputDebounce);
  if (gone) return const [];
  final limit = k.limit;
  try {
    return await ref.read(trackRepositoryProvider).previewByRules(
      parseRules(k.rules).expr,
      sort: k.sort.sortOption,
      limit: limit != null && limit < 30 ? limit : 30,
      mostPlayed: k.sort == SmartSort.mostPlayed,
      randomSeed: k.sort == SmartSort.random ? sessionSeed : null,
      cards: [for (final c in k.cards.split('\n')) if (c.isNotEmpty) parseRules(c).expr],
    );
  } catch (e, st) {
    AppLog.e('smart preview failed', e, st);
    rethrow;
  }
});
