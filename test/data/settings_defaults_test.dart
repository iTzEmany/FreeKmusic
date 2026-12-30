import 'package:codecore/core/platform.dart' show isDesktop;
import 'package:codecore/core/play_repeat.dart';
import 'package:codecore/data/settings/codecs/app_settings_codec.dart';
import 'package:codecore/data/settings/codecs/settings_reader.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/data/settings/playback_session_store.dart';
import 'package:codecore/data/settings/pref_keys.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

AppSettings _read(Map<String, Object> prefs) => SettingsStore.withStore(MemoryKeyValueStore(prefs)).readSettings();

void main() {
  test('every default read from empty prefs encodes like const AppSettings()', () {
    final a = AppSettingsCodec.encode(_read({})), b = AppSettingsCodec.encode(
        // closeToTray's default depends on the platform (on by default on Windows).
        const AppSettings().copyWith(closeToTray: closeToTrayDefault(), playerBars: isDesktop));
    for (final k in {...a.keys, ...b.keys}) {
      expect(a[k], b[k], reason: k);
    }
  });

  test('the defaults themselves are pinned to literals', () {
    const d = AppSettings();
    expect(d.karaokeLevel, 0.2);
    expect(d.suggestContinueHere, isTrue);
    expect(d.librarySort, 'recent');
    expect(d.listSorts, isEmpty);
    expect(d.offlineCapMb, 2048);
    expect(d.jamLatencyMs, 0);
    expect(d.receiveFromLan, isFalse);
    expect(d.showUndoSnackbar, isTrue);
    expect(d.iconFollow, IconFollow.ask);
  });

  test('damaged eq gain strings are dropped', () {
    expect(_read({'eqGains.speaker': ['x', '1.5', '']}).eqSpeaker.custom, [1.5]);
  });

  group('PlaybackSessionStore', () {
    PlaybackSessionStore store(Map<String, Object> p) {
      final kv = MemoryKeyValueStore(p);
      return PlaybackSessionStore(SettingsReader(kv), kv);
    }

    test('a damaged session key falls back to the legacy keys', () {
      final s = store({PrefKeys.playbackSession: '{not json', PrefKeys.lastQueueIds: ['4', 'x', '7'], PrefKeys.lastIndex: 1})
          .readPlayback();
      expect(s.queueIds, [4, 7]);
      expect(s.index, 1);
    });

    test('legacy defaults: volume 1.0, repeat off; a non-String lastListKey is ignored', () {
      final s = store({PrefKeys.lastListKey: 5}).readPlayback();
      expect(s.volume, 1.0);
      expect(s.repeat, PlayRepeat.off);
      expect(s.listKey, isNull);
    });
  });

  group('SettingsReader', () {
    test('an int under a bool key reads as absent', () {
      expect(SettingsReader(MemoryKeyValueStore({'k': 3})).get<bool>('k'), isNull);
    });

    test('a List<dynamic> of strings reads as List<String>', () {
      final kv = MemoryKeyValueStore({'k': <dynamic>['a', 'b']});
      expect(SettingsReader(kv).get<List<String>>('k'), ['a', 'b']);
    });

    test('jsonMap: a non-Map JSON value is an empty map', () {
      expect(SettingsReader(MemoryKeyValueStore({'k': '[1,2]'})).jsonMap<String>('k', (v) => '$v'), isEmpty);
    });
  });
}
