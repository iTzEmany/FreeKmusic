import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/settings/settings_store.dart' show SettingsStore, migrateMobileData;
import 'package:codecore/providers/shuffle_plus_providers.dart' show ShufflePlusBlock, shufflePlusBlock;
import 'package:codecore/services/releases/check_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-1017): four mobile-data consents with opposite polarity and the table «what uses mobile data today».
// Phase 185.1 flipped ONLY the key layer: the four old keys are now read just by the migration, so this table is built from the
// OLD keys migrated into `mobileData.*` (and read through the new consumers' predicate). The table itself is unchanged.
const _cell = NetworkKind(metered: true);

Future<SettingsStore> _store(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  await migrateMobileData(p); // 185.1: the old keys are only read here
  return SettingsStore(p);
}

/// What uses mobile data with these keys: the four functions, each answered the way the app decides it today.
Future<Map<String, bool>> usesMobileData(SettingsStore store) async {
  final s = store.readSettings();
  return {
    // stream_providers.dart: `prefetchOnMetered: () => settings.mobilePrefetch`.
    // KEY-ONLY: echoes the setting, not the real decision (a closure, untestable without a lib change). Phase 185 must add a test on the real predicate.
    'prefetch (key-only)': s.mobilePrefetch,
    // enrich_completer_providers.dart: the run stops when `net.metered && !settings.mobileEnrich`.
    // KEY-ONLY: echoes the setting, not the real decision (a closure, untestable without a lib change). Phase 185 must add a test on the real predicate.
    'enrich (key-only)': s.mobileEnrich,
    // Casuale+, Daylist, genre mix and similar songs: blocked when `unmeteredOnly && metered`.
    'suggestions': shufflePlusBlock(jam: false, toolAvailable: true, metered: true, unmeteredOnly: !s.mobileSuggestions, stopped: false) != ShufflePlusBlock.metered,
    // The release round is due on mobile data unless `mobileReleases` is off.
    'releases': isCheckDue(lastRunAt: null, retryAt: null, now: DateTime(2024), hasArtists: true, network: _cell, unmeteredOnly: !store.releasesOnMobile),
  };
}

void main() {
  test('the new keys and their defaults (the old four, same polarity now): pre-load and releases allowed, enrich and suggestions not', () async {
    final store = await _store({});
    final s = store.readSettings();
    expect((s.mobilePrefetch, s.mobileEnrich, s.mobileSuggestions, store.releasesOnMobile), (true, false, false, true));
  });

  test('with the defaults only pre-loading and the release round use mobile data', () async {
    expect(await usesMobileData(await _store({})), {'prefetch (key-only)': true, 'enrich (key-only)': false, 'suggestions': false, 'releases': true});
  });

  test('each key flips only its own function (the table phase 185 must keep)', () async {
    final flips = <(String, Object), String>{
      ('prefetchOnMobile', false): 'prefetch (key-only)',
      ('enrichOnMetered', true): 'enrich (key-only)',
      ('shufflePlusUnmeteredOnly', false): 'suggestions',
      ('releasesUnmeteredOnly', true): 'releases',
    };
    final base = await usesMobileData(await _store({}));
    for (final e in flips.entries) {
      final got = await usesMobileData(await _store({e.key.$1: e.key.$2}));
      expect(got[e.value], !base[e.value]!, reason: e.key.$1);
      expect({for (final k in got.keys.where((k) => k != e.value)) k: got[k]}, {for (final k in base.keys.where((k) => k != e.value)) k: base[k]}, reason: '${e.key.$1} touches nothing else');
    }
  });

  test('all four flipped from their defaults give the opposite table', () async {
    final s = await _store({'prefetchOnMobile': false, 'enrichOnMetered': true, 'shufflePlusUnmeteredOnly': false, 'releasesUnmeteredOnly': true});
    expect(await usesMobileData(s), {'prefetch (key-only)': false, 'enrich (key-only)': true, 'suggestions': true, 'releases': false});
  });
}
