import 'dart:convert';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/play_queue.dart' show PlayRepeat;
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 191.4 (F-1301): the playback session is ONE key; the ten loose keys are only read when it is missing.
const _full = SavedPlayback(
  queueIds: [4, 5, 6], index: 1, positionMs: 1234, volume: 0.5, shuffle: true, repeat: PlayRepeat.all,
  contextKind: 2, contextName: 'Mine', listKey: 'all', userAhead: 1,
);

void main() {
  test('writePlayback writes exactly one key and readPlayback reads it back', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await SettingsStore(prefs).writePlayback(_full);
    expect(prefs.getKeys(), {'playbackSession'});
    expect((jsonDecode(prefs.getString('playbackSession')!) as Map)['ids'], [4, 5, 6]);
    final r = SettingsStore(prefs).readPlayback();
    expect(r.queueIds, [4, 5, 6]);
    expect((r.index, r.positionMs, r.volume, r.shuffle, r.repeat, r.contextKind, r.contextName, r.listKey, r.userAhead), (1, 1234, 0.5, true, PlayRepeat.all, 2, 'Mine', 'all', 1));
  });

  test('without context and list key they come back null', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore(await SharedPreferences.getInstance());
    await s.writePlayback(const SavedPlayback(queueIds: [1]));
    final r = s.readPlayback();
    expect((r.contextKind, r.contextName, r.listKey), (null, null, null));
  });

  test('the old ten keys are read when the new key is missing, and lose to it when both exist', () async {
    SharedPreferences.setMockInitialValues({
      'lastQueueIds': ['7', '8'], 'lastQueueUser': 1, 'lastIndex': 1, 'lastPositionMs': 500, 'volume': 0.25,
      'shuffle': true, 'repeat': 'one', 'lastContextKind': 1, 'lastContextName': 'Old', 'lastListKey': 'k',
    });
    final prefs = await SharedPreferences.getInstance();
    final old = SettingsStore(prefs).readPlayback();
    expect(old.queueIds, [7, 8]);
    expect((old.index, old.positionMs, old.volume, old.shuffle, old.repeat, old.contextName, old.listKey, old.userAhead), (1, 500, 0.25, true, PlayRepeat.one, 'Old', 'k', 1));
    await SettingsStore(prefs).writePlayback(_full);
    expect(SettingsStore(prefs).readPlayback().queueIds, [4, 5, 6]);
    expect(prefs.getStringList('lastQueueIds'), ['7', '8'], reason: 'the old keys stay for a return to 1.9.0');
  });

  test('a damaged session key falls back to the old keys', () async {
    SharedPreferences.setMockInitialValues({'playbackSession': '{nope', 'lastQueueIds': ['3']});
    expect(SettingsStore(await SharedPreferences.getInstance()).readPlayback().queueIds, [3]);
  });

  test('a queue of online entries only has no library id: the persistence does not write over the last queue', () {
    // The write itself is skipped in PlaybackPersistence.flush (restore_characterization_test).
    final q = savedQueue([-1, -2, -3], 1, userAhead: 1);
    expect(q.ids, isEmpty);
    expect((q.index, q.userAhead), (0, 0));
  });

  test('a mixed queue keeps the library ids and moves the index to the library entry that followed an online current', () {
    final q = savedQueue([7, -1, 8, 9], 1, userAhead: 2);
    expect(q.ids, [7, 8, 9]);
    expect((q.index, q.userAhead), (1, 1));
  });
}
