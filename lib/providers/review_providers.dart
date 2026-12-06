import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/review_queries.dart';
import '../data/repositories/track_marks_repository.dart';
import 'database_providers.dart';
import 'online_providers.dart';
import 'second_opinion_providers.dart';
import 'settings_providers.dart';

final reviewQueriesProvider = Provider<ReviewQueries>(
  (ref) => ReviewQueries(ref.watch(databaseProvider)),
);

/// The tracks the user dismissed with «Va bene così», kept in the settings.
class ReviewDismissedNotifier extends Notifier<Set<int>> {
  late Future<void> loaded;

  @override
  Set<int> build() {
    loaded = loadMarks(ref, TrackMark.reviewDismissed, (s) => state = s);
    return const {};
  }

  Future<void> add(Set<int> ids) async {
    await loaded;
    state = {...state, ...ids};
    await ref.read(trackMarksRepositoryProvider).setMarks(ids, TrackMark.reviewDismissed, true);
  }

  Future<void> remove(Set<int> ids) async {
    await loaded;
    state = state.difference(ids);
    await ref.read(trackMarksRepositoryProvider).setMarks(ids, TrackMark.reviewDismissed, false);
  }
}

final reviewDismissedProvider =
    NotifierProvider<ReviewDismissedNotifier, Set<int>>(
      ReviewDismissedNotifier.new,
    );

enum ReviewRetryResult { started, busy }

class ReviewActions {
  ReviewActions(this._ref);

  final Ref _ref;

  /// «Riprova»: the manual enrichment job (the same as «Arricchisci») asks the
  /// online sources again, even for tracks it gave up on; then YouTube Music
  /// gives its second opinion on the ones that still have holes.
  Future<ReviewRetryResult> retry(Set<int> ids) async {
    if (_ref.read(enrichJobProvider).running ||
        _ref.read(secondOpinionJobProvider).running) {
      return ReviewRetryResult.busy;
    }
    final list = ids.toList();
    final started = _ref.read(enrichJobProvider.notifier).start(
          list,
          onFinished: () => unawaited(
              _ref.read(secondOpinionJobProvider.notifier).run(list, force: true)),
        );
    return started ? ReviewRetryResult.started : ReviewRetryResult.busy;
  }

  Future<void> dismiss(Set<int> ids) =>
      _ref.read(reviewDismissedProvider.notifier).add(ids);

  Future<void> undismiss(Set<int> ids) =>
      _ref.read(reviewDismissedProvider.notifier).remove(ids);
}

final reviewActionsProvider = Provider<ReviewActions>(ReviewActions.new);
