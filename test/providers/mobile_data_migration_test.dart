import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/backup/backup_service.dart' show applySettingsJson, kRetiredSettingKeys, pruneRetiredSettings;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 185.1 (F-1017, D-863, D-888): the four old switches become `mobileData.*` without changing what uses mobile data.
// Effective rule: a function uses mobile data when the general switch is on OR its exception is on.

const _old = ['prefetchOnMobile', 'enrichOnMetered', 'shufflePlusUnmeteredOnly', 'releasesUnmeteredOnly'];

/// What uses mobile data under the OLD rules (the four keys, with their old defaults).
Map<String, bool> _before(Map<String, Object> o) => {
  'prefetch': (o['prefetchOnMobile'] as bool?) ?? true,
  'enrich': (o['enrichOnMetered'] as bool?) ?? false,
  'suggestions': !((o['shufflePlusUnmeteredOnly'] as bool?) ?? true),
  'releases': !((o['releasesUnmeteredOnly'] as bool?) ?? false),
};

Map<String, bool> _after(SharedPreferences p) {
  final s = SettingsStore(p).readSettings();
  return {'prefetch': s.mobilePrefetch, 'enrich': s.mobileEnrich, 'suggestions': s.mobileSuggestions, 'releases': s.mobileReleases};
}

Future<SharedPreferences> _prefs(Map<String, Object> v) async {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

void main() {
  test('every combination of the four old keys: «what uses mobile data» is identical before and after (start path)', () async {
    for (var m = 0; m < 16; m++) {
      final o = <String, Object>{for (var i = 0; i < 4; i++) _old[i]: m & (1 << i) != 0};
      final p = await _prefs({...o});
      await pruneRetiredSettings(p);
      expect(_after(p), _before(o), reason: '$o');
      expect(_old.any(p.containsKey), isFalse, reason: 'the old keys are pruned after the migration');
      expect(p.getBool('mobileData'), _before(o).values.every((v) => v), reason: 'general on only when all four allowed it');
    }
  });

  test('defaults: nothing stored, or an old install with no old key: same table as the old defaults, no key written', () async {
    final p = await _prefs({});
    await pruneRetiredSettings(p);
    expect(_after(p), _before({}));
    expect(p.getKeys(), isEmpty);
  });

  test('an old install with only some old keys: the missing ones take their old default', () async {
    final p = await _prefs({'enrichOnMetered': true});
    await pruneRetiredSettings(p);
    expect(_after(p), {'prefetch': true, 'enrich': true, 'suggestions': false, 'releases': true});
  });

  test('idempotent: a second run changes nothing, and a user choice made after the migration is not overwritten', () async {
    final p = await _prefs({'prefetchOnMobile': false});
    await pruneRetiredSettings(p);
    await SettingsStore(p).writeSettings(SettingsStore(p).readSettings().copyWith(mobileDataEnrich: true));
    final first = {for (final k in p.getKeys()) k: p.get(k)};
    await pruneRetiredSettings(p);
    expect({for (final k in p.getKeys()) k: p.get(k)}, first);
    expect(p.getBool('mobileData.enrich'), isTrue);
  });

  test('general off: only the functions whose exception is on use mobile data; general on: all do, exceptions kept', () async {
    final p = await _prefs({'mobileData': false, 'mobileData.prefetch': false, 'mobileData.enrich': true, 'mobileData.suggestions': false, 'mobileData.releases': false});
    expect(_after(p), {'prefetch': false, 'enrich': true, 'suggestions': false, 'releases': false});
    await p.setBool('mobileData', true);
    expect(_after(p), {'prefetch': true, 'enrich': true, 'suggestions': true, 'releases': true});
    expect(p.getBool('mobileData.prefetch'), isFalse);
  });

  test('a 1.9.0 backup with the four old keys restores into the same behaviour, over newer local keys, and the old keys go', () async {
    final p = await _prefs({'mobileData': true, 'mobileData.prefetch': true, 'mobileData.enrich': true, 'mobileData.suggestions': true, 'mobileData.releases': true});
    final backup = <String, dynamic>{
      'prefetchOnMobile': {'t': 'bool', 'v': false},
      'enrichOnMetered': {'t': 'bool', 'v': true},
      'shufflePlusUnmeteredOnly': {'t': 'bool', 'v': true},
      'releasesUnmeteredOnly': {'t': 'bool', 'v': true},
    };
    await applySettingsJson(p, backup);
    expect(_after(p), {'prefetch': false, 'enrich': true, 'suggestions': false, 'releases': false});
    expect(_old.any(p.containsKey), isFalse);
  });

  test('a backup written by this version restores its mobileData keys as they are', () async {
    final p = await _prefs({});
    await applySettingsJson(p, {
      'mobileData': {'t': 'bool', 'v': false},
      'mobileData.prefetch': {'t': 'bool', 'v': false},
      'mobileData.enrich': {'t': 'bool', 'v': true},
      'mobileData.suggestions': {'t': 'bool', 'v': false},
      'mobileData.releases': {'t': 'bool', 'v': false},
    });
    expect(_after(p), {'prefetch': false, 'enrich': true, 'suggestions': false, 'releases': false});
  });

  test('the four old keys are in kRetiredSettingKeys', () {
    expect(kRetiredSettingKeys.containsAll(_old), isTrue);
  });
}
