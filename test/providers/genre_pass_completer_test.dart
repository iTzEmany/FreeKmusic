// Phase 273.3: the genre pass of the app's completer.
import 'package:codecore/core/clock.dart';
import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/enrich_completer_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/user_activity_provider.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/delete_dir.dart';
import '../support/enrich_fakes.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(autoEnrich: true, autoLyrics: false, creditsDetails: false, autoCuriosities: false);
}

class _Net extends NetworkProbe {
  _Net() : super(android: false);

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<NetworkKind> current() async => const NetworkKind();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a complete library still gets the genre pass, and again after the source rested', () async {
    SharedPreferences.setMockInitialValues({'recogPassDone': 1000});
    final store = SettingsStore(await SharedPreferences.getInstance());
    fakeAsync((time) {
      // The database's clock and MusicBrainz's rest follow the fake time.
      var base = DateTime(2026, 6, 1).millisecondsSinceEpoch;
      nowMsOverride = () => base + time.elapsed.inMilliseconds;
      addTearDown(() => nowMsOverride = null);
      final r = EnrichRig(genres: true);
      r.web.musicBrainz503 = true;
      final user = UserActivity();
      final c = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(r.db),
        enrichEngineProvider.overrideWithValue(r.engine),
        creditsRepositoryProvider.overrideWithValue(r.credits),
        settingsProvider.overrideWith(_Settings.new),
        networkProbeProvider.overrideWithValue(_Net()),
        userActivityProvider.overrideWithValue(user),
        activityProvider.overrideWithValue(const ActivityState([], [])),
      ]);
      // Nothing left for the main round: every field filled, a cover, lyrics.
      r.add(album: 'Al', genre: 'Rock', year: 2000, trackNumber: 1, hasCover: true).ignore();
      time.flushMicrotasks();
      final notifier = c.read(enrichCompleterProvider.notifier)..activity = user;
      notifier.start().ignore();
      time.elapse(const Duration(seconds: 30));
      final asked = r.web.count('musicbrainz');
      expect(asked, greaterThan(0));
      r.web.musicBrainz503 = false;
      time.elapse(EnrichCompleterNotifier.genreRetryAfter);
      time.flushMicrotasks();
      expect(r.web.count('musicbrainz'), greaterThan(asked));
      var due = -1;
      r.credits.dueGenreIds(const {}).then((ids) => due = ids.length).ignore();
      time.flushMicrotasks();
      expect(due, 0);
      c.dispose();
      r.db.close().ignore();
      time.flushMicrotasks();
      deleteDirRetrying(r.tmp).ignore();
    });
  });
}
