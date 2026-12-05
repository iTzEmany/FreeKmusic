// Wire fixture of the v1.9.0 `settings` of GET /sync/collections (task 181.2): read only, never rewritten.
// It includes `shufflePlus` and `shufflePlusEvery`.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/share/settings_sync.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _fixture() =>
    (jsonDecode(File('test/fixtures/wire/1.9.0/sync/settings_1_9_0.json').readAsStringSync()) as Map).cast();

void main() {
  test('every key of the 1.9.0 payload is still a synced key and every value is valid', () {
    final f = _fixture();
    // CHAR-DEFECT F-1014: flips on purpose in phase 182 (182.5) when the new side stops reading shufflePlus (then it is no longer synced).
    expect(f.keys.toSet(), syncedSettingKeys);
    expect(parseSyncedSettings(f), f);
  });

  test('the payload is applied: accent, language, speed and shufflePlus of the other device arrive', () {
    final changes = planSettings({}, parseSyncedSettings(_fixture()));
    final s = applySettings(const AppSettings(), changes);
    expect((s.accent, s.fontScale, s.compactMode, s.language, s.playbackSpeed), ('verde', 1.15, true, 'de', 1.25));
    expect((s.crossfadeSeconds, s.shufflePlus, s.shufflePlusEvery, s.librarySortAscending), (8, true, 6, true));
  });

  test('a key that is not synced or a hostile value in a 1.9.0 payload is dropped, the rest is kept', () {
    final f = _fixture()
      ..['downloadLocation'] = '/home/x'
      ..['fontScale'] = 3.0
      ..['shufflePlusEvery'] = 99
      ..['theme'] = 'custom:ff00ff';
    final got = parseSyncedSettings(f);
    for (final k in ['downloadLocation', 'fontScale', 'shufflePlusEvery', 'theme']) {
      expect(got.containsKey(k), isFalse, reason: k);
    }
    expect(got['shufflePlus'], true);
    expect(got.length, _fixture().length - 3);
  });

  test('what this version sends for the same values has the same keys as the 1.9.0 payload', () {
    final s = applySettings(const AppSettings(), planSettings({}, parseSyncedSettings(_fixture())));
    expect(syncedSettings(s).keys.toList(), _fixture().keys.toList());
  });
}
