import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../services/tags/metadata_god_init.dart';
import '../services/traits/bridge_traits.dart';
import '../services/traits/language_refresh.dart';
import '../services/traits/traits_runner.dart';
import 'database_providers.dart';
import 'startup_providers.dart' show startupSettledProvider;
import 'traits_providers.dart';
import 'user_activity_provider.dart';

/// Once the app has settled, then each time the songs are written: the languages of the changed texts and the
/// measuring rules. Watched from the app's root.
final traitsStartProvider = Provider<void>((ref) {
  final activity = ref.watch(userActivityProvider);
  var disposed = false, running = false, again = false;
  StreamSubscription<Object?>? changes;
  Timer? soon;
  AppLifecycleListener? lifecycle;
  ref.onDispose(() {
    disposed = true;
    lifecycle?.dispose();
    soon?.cancel();
    changes?.cancel();
  });

  Future<void> languages() async {
    again = true;
    if (running) return;
    running = true;
    try {
      final repository = ref.read(trackTraitsRepositoryProvider);
      while (again && !disposed) {
        again = false;
        final n = await refreshLanguages(
          repository,
          languagesWithBridge,
          prepare: ensureMetadataGod,
          cancelled: () => disposed,
        );
        if (n > 0) AppLog.d('languages: $n songs read');
      }
    } on Object catch (e, st) {
      AppLog.w('languages not read, will carry on at the next change', e, st);
    } finally {
      running = false;
    }
  }

  ref.read(startupSettledProvider.future).then((_) {
    if (disposed) return;
    final db = ref.read(databaseProvider);
    final runner = ref.read(traitsRunnerProvider.notifier);
    // Only `tracks`: the measuring and the languages write `track_traits`, never this.
    changes = db.tableUpdates(TableUpdateQuery.onTable(db.tracks)).listen((_) {
      soon ??= Timer(const Duration(seconds: 1), () {
        soon = null;
        runner.poke();
        fireAndLog(languages(), 'languages');
      });
    });
    // An SD card put back while away: look at the unreachable files again.
    lifecycle = AppLifecycleListener(onResume: runner.recheck);
    runner.start(() => activity.idleFor(TraitsRunner.idleSpan));
    fireAndLog(languages(), 'languages');
  });
});
