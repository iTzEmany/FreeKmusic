// Phase 273.3: the genre pass of the app's completer.
import 'package:codecore/core/clock.dart';
import 'package:codecore/providers/activity_log_providers.dart';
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
  _Settings({this.curio = false});

  final bool curio;

  @override
  AppSettings build() => AppSettings(autoEnrich: true, autoLyrics: false, creditsDetails: false, autoCuriosities: curio);
}

class _Net extends NetworkProbe {
  _Net() : super(android: false);

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<NetworkKind> current() async => const NetworkKind();
}

/// A completer whose curiosities round takes 2 fake minutes a song, over 8 songs that need nothing else.
void _slowCurio(
  SettingsStore store, {
  required bool resting,
  required void Function(FakeAsync time, EnrichRig r, ProviderContainer c, List<LogEntry> lines) body,
}) {
  fakeAsync((time) {
    var base = DateTime(2026, 6, 1).millisecondsSinceEpoch;
    nowMsOverride = () => base + time.elapsed.inMilliseconds;
    addTearDown(() => nowMsOverride = null);
    final r = EnrichRig(genres: true);
    r.web.musicBrainz503 = resting;
    r.finder.during = () => Future<void>.delayed(const Duration(minutes: 2));
    final user = UserActivity();
    final c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(r.db),
      enrichEngineProvider.overrideWithValue(r.engine),
      creditsRepositoryProvider.overrideWithValue(r.credits),
      settingsProvider.overrideWith(() => _Settings(curio: true)),
      networkProbeProvider.overrideWithValue(_Net()),
      userActivityProvider.overrideWithValue(user),
      activityProvider.overrideWithValue(const ActivityState([], [])),
    ]);
    for (var i = 0; i < 8; i++) {
      r.add(path: '/$i.mp3', album: 'Al', genre: 'Rock', year: 2000, trackNumber: 1, hasCover: true).ignore();
    }
    time.flushMicrotasks();
    final lines = <LogEntry>[];
    c.read(enrichCompleterProvider.notifier)
      ..activity = user
      ..addLog = ((e) async => lines.add(e))
      ..start().ignore();
    time.elapse(const Duration(seconds: 30));
    body(time, r, c, lines);
    c.read(enrichCompleterProvider.notifier).cancel();
    time.elapse(const Duration(minutes: 3));
    c.dispose();
    r.db.close().ignore();
    time.flushMicrotasks();
    deleteDirRetrying(r.tmp).ignore();
  });
}

int _due(FakeAsync time, EnrichRig r) {
  var due = -1;
  r.credits.dueGenreIds(const {}).then((ids) => due = ids.length).ignore();
  time.flushMicrotasks();
  return due;
}

bool _genreLine(LogEntry e) => (e.detail!['updated'] as Map).containsKey('genres') || (e.detail!['none'] as Map).containsKey('genres');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a resting source is retried during the curiosities round, which then goes on', () async {
    SharedPreferences.setMockInitialValues({'recogPassDone': 1000});
    final store = SettingsStore(await SharedPreferences.getInstance());
    _slowCurio(store, resting: true, body: (time, r, c, lines) {
      expect(c.read(enrichCompleterProvider).resting, isTrue, reason: 'as soon as the pass ends');
      expect(r.finder.calls, 1, reason: 'the curiosities are still going');
      final curio = c.read(enrichCompleterProvider).curio!;
      expect(curio.total, 8);
      time.elapse(const Duration(minutes: 2));
      expect(c.read(enrichCompleterProvider).curio!.done, curio.done + 1, reason: 'moves at each song, not each block');
      r.web.musicBrainz503 = false;
      time.elapse(EnrichCompleterNotifier.genreRetryAfter);
      expect(_due(time, r), 0);
      expect(r.finder.calls, lessThan(8));
      expect(c.read(enrichCompleterProvider).resting, isFalse);
      time.elapse(const Duration(minutes: 30));
      expect(r.finder.calls, 8, reason: 'from their bookmark: none asked twice');
      expect(c.read(enrichCompleterProvider).running, isFalse);
    });
  });

  test('a source that keeps resting is tried at most every 5 minutes', () async {
    SharedPreferences.setMockInitialValues({'recogPassDone': 1000});
    final store = SettingsStore(await SharedPreferences.getInstance());
    _slowCurio(store, resting: true, body: (time, r, c, lines) {
      time.elapse(const Duration(minutes: 40));
      expect(r.web.count('musicbrainz'), inInclusiveRange(2, 9));
      expect(r.finder.calls, 8);
    });
  });

  test('the genre line is written when the pass ends, once; a new start goes through the genres first', () async {
    SharedPreferences.setMockInitialValues({'recogPassDone': 1000});
    final store = SettingsStore(await SharedPreferences.getInstance());
    _slowCurio(store, resting: false, body: (time, r, c, lines) {
      expect(lines.where(_genreLine), hasLength(1));
      expect(r.finder.calls, 1);
      r.add(path: '/new.mp3', album: 'Al', genre: 'Rock', year: 2000, trackNumber: 1, hasCover: true).ignore();
      time.flushMicrotasks();
      c.read(enrichCompleterProvider.notifier).start().ignore();
      time.elapse(const Duration(minutes: 3));
      expect(_due(time, r), 0);
      expect(r.finder.calls, lessThan(9));
      time.elapse(const Duration(minutes: 30));
      expect(r.finder.calls, 9);
      expect(lines.where(_genreLine), hasLength(2), reason: 'one for each pass');
    });
  });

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
