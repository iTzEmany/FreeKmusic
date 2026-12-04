import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/play_queue.dart' show PlayRepeat;
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-1301): the playback session is ten loose preference keys, written on every flush.
const _tenKeys = {'lastQueueIds', 'lastQueueUser', 'lastIndex', 'lastPositionMs', 'volume', 'shuffle', 'repeat', 'lastContextKind', 'lastContextName', 'lastListKey'};

void main() {
  test('writePlayback writes exactly ten keys and readPlayback reads them back', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.writePlayback(const SavedPlayback(
      queueIds: [4, 5, 6], index: 1, positionMs: 1234, volume: 0.5, shuffle: true, repeat: PlayRepeat.all,
      contextKind: 2, contextName: 'Mine', listKey: 'all', userAhead: 1,
    ));
    expect(prefs.getKeys(), _tenKeys);
    expect(prefs.getStringList('lastQueueIds'), ['4', '5', '6']);
    final r = SettingsStore(prefs).readPlayback();
    expect(r.queueIds, [4, 5, 6]);
    expect((r.index, r.positionMs, r.volume, r.shuffle, r.repeat, r.contextKind, r.contextName, r.listKey, r.userAhead), (1, 1234, 0.5, true, PlayRepeat.all, 2, 'Mine', 'all', 1));
  });

  test('without context and list key the two optional keys are removed: eight keys stay', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await SettingsStore(prefs).writePlayback(const SavedPlayback(queueIds: [1]));
    expect(prefs.getKeys(), _tenKeys.difference({'lastContextKind', 'lastContextName', 'lastListKey'}));
  });

  test('a queue of online entries only is saved as an empty list, but position, volume and mode are still written', () async {
    // CHAR-DEFECT F-1301: flips on purpose in phase 191
    final q = savedQueue([-1, -2, -3], 1, userAhead: 1);
    expect(q.ids, isEmpty, reason: 'no library id survives: online entries are dropped');
    expect((q.index, q.userAhead), (0, 0));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.writePlayback(SavedPlayback(
      queueIds: q.ids, index: q.index, positionMs: 98765, volume: 0.3, shuffle: true, repeat: PlayRepeat.one, contextKind: 1, contextName: 'Online', userAhead: q.userAhead,
    ));
    expect(prefs.getKeys(), _tenKeys.difference({'lastListKey'}), reason: 'nine keys written for a session with nothing to restore');
    expect(prefs.getStringList('lastQueueIds'), isEmpty);
    expect(prefs.getInt('lastPositionMs'), 98765, reason: 'the position of an online track stays, next to an empty queue');
    expect(s.readPlayback().queueIds, isEmpty);
  });

  test('a mixed queue keeps the library ids and moves the index to the library entry that followed an online current', () {
    final q = savedQueue([7, -1, 8, 9], 1, userAhead: 2);
    expect(q.ids, [7, 8, 9]);
    expect((q.index, q.userAhead), (1, 1));
  });
}
