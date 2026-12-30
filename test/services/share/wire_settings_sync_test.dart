// Wire fixture of the v1.9.0 `settings` of GET /sync/collections (task 181.2): read only, never rewritten.
// It includes `shufflePlus` and `shufflePlusEvery`; since 182.5 the new side ignores `shufflePlus` (it stays local).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _fixture() =>
    (jsonDecode(File('test/fixtures/wire/1.9.0/sync/settings_1_9_0.json').readAsStringSync()) as Map).cast();

/// Synced keys newer than 1.9.0: an older device ignores them.
const _newer = {'listSorts'};

void main() {
  test('every key of the 1.9.0 payload but shufflePlus is still a synced key and every value is valid', () {
    final f = _fixture();
    expect(f.keys.toSet().difference(syncedSettingKeys), {'shufflePlus'});
    expect(syncedSettingKeys.difference(f.keys.toSet()), _newer);
    expect(parseSyncedSettings(f), {...f}..remove('shufflePlus'));
  });

  test('the payload is applied: accent, language and speed of the other device arrive, its shufflePlus does not', () {
    final changes = planSettings({}, parseSyncedSettings(_fixture()));
    final s = applySettings(const AppSettings(), changes);
    expect((s.accent, s.fontScale, s.compactMode, s.language, s.playbackSpeed), ('verde', 1.15, true, 'de', 1.25));
    expect((s.crossfadeSeconds, s.shufflePlusEvery, s.librarySortAscending), (8, 6, true));
    expect(s.shufflePlus, isFalse, reason: 'the local shuffle button is left as it is');
    const on = AppSettings(shufflePlus: true);
    expect(applySettings(on, changes).shufflePlus, isTrue);
  });

  test('a key that is not synced or a hostile value in a 1.9.0 payload is dropped, the rest is kept', () {
    final f = _fixture()
      ..['downloadLocation'] = '/home/x'
      ..['fontScale'] = 3.0
      ..['shufflePlusEvery'] = 99
      ..['theme'] = 'custom:ff00ff'
      ..['playerBars'] = true; // synced by an older version, D-1549
    final got = parseSyncedSettings(f);
    for (final k in ['downloadLocation', 'playerBars', 'fontScale', 'shufflePlusEvery', 'theme']) {
      expect(got.containsKey(k), isFalse, reason: k);
    }
    expect(got.containsKey('shufflePlus'), isFalse);
    expect(got.length, _fixture().length - 4);
  });

  test('what this version sends for the same values has the keys of the 1.9.0 payload plus the newer ones', () {
    final s = applySettings(const AppSettings(), planSettings({}, parseSyncedSettings(_fixture())));
    expect(syncedSettings(s).keys.toSet().intersection(_newer), _newer);
    expect(syncedSettings(s).keys.where((k) => !_newer.contains(k)).toList(), _fixture().keys.where((k) => k != 'shufflePlus').toList());
  });
}
