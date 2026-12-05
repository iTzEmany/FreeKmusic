import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show ShufflePlusBlock, shufflePlusBlock;
import 'package:codecore/services/releases/check_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-1017): four mobile-data consents with opposite polarity and the table «what uses mobile data today».
// Green before and after phase 185: the new `mobileData.*` keys must reproduce this table from the defaults (and from a migrated install).
const _cell = NetworkKind(metered: true);

Future<SettingsStore> _store(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  return SettingsStore(await SharedPreferences.getInstance());
}

/// What uses mobile data with these keys: the four functions, each answered the way the app decides it today.
Future<Map<String, bool>> usesMobileData(SettingsStore store) async {
  final s = store.readSettings();
  return {
    // stream_providers.dart: `prefetchOnMetered: () => settings.prefetchOnMobile`.
    // KEY-ONLY: echoes the setting, not the real decision (a closure, untestable without a lib change). Phase 185 must add a test on the real predicate.
    'prefetch (key-only)': s.prefetchOnMobile,
    // enrich_completer_providers.dart: the run stops when `net.metered && !settings.enrichOnMetered`.
    // KEY-ONLY: echoes the setting, not the real decision (a closure, untestable without a lib change). Phase 185 must add a test on the real predicate.
    'enrich (key-only)': s.enrichOnMetered,
    // Casuale+, Daylist, genre mix and similar songs: blocked when `unmeteredOnly && metered`.
    'suggestions': shufflePlusBlock(jam: false, toolAvailable: true, metered: true, unmeteredOnly: s.shufflePlusUnmeteredOnly, stopped: false) != ShufflePlusBlock.metered,
    // The release round is due on mobile data unless `releasesUnmeteredOnly`.
    'releases': isCheckDue(lastRunAt: null, retryAt: null, now: DateTime(2024), hasArtists: true, network: _cell, unmeteredOnly: store.releasesUnmeteredOnly),
  };
}

void main() {
  test('the four keys and their defaults: two say «only on Wi-Fi», two say «also on mobile data»', () async {
    final store = await _store({});
    final s = store.readSettings();
    expect((s.prefetchOnMobile, s.enrichOnMetered, s.shufflePlusUnmeteredOnly, store.releasesUnmeteredOnly), (true, false, true, false));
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
