// Flipped by D-1089 (fase 251): a new command (repeat) joins the protocol; the cases below stay true for a 1.9.0 peer.
// Characterization test (phase 243.4): what a Jam peer of 1.9.0 and today's code read from each other.
// - the 1.9.0 STATE of the wire fixture is read and written back as it came;
// - keys it does not know (`rep`, `extra`) are ignored without error;
// - a command it does not know is not a command: `JamCommand.tryParse` is null (what host and
//   bridge answer then is not pinned here).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/jam/jam_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _fixture(String name) =>
    jsonDecode(File('test/fixtures/wire/1.9.0/jam/$name').readAsStringSync()) as Map<String, Object?>;

void main() {
  Map<String, Object?> stateJson() => ((_fixture('01_state.json')['body']! as Map)['state']! as Map).cast<String, Object?>();

  test('the 1.9.0 state is read and written back unchanged', () {
    final s = JamState.tryParse(stateJson());
    expect(s, isNotNull);
    expect(s!.version, 3);
    expect(s.items.map((i) => i.title), ['Song', 'Second']);
    expect(s.hostDeviceId, 'host');
    expect(s.toJson(), stateJson());
  });

  test('keys of a newer peer (rep, extra) are ignored: same state, no error', () {
    final j = {...stateJson(), 'rep': 'one', 'extra': {'a': 1}};
    final s = JamState.tryParse(j);
    expect(s, isNotNull);
    expect(s!.toJson(), stateJson());
    final item = (j['items']! as List).first as Map;
    final withRep = {...j, 'items': [{...item, 'rep': 1}, ...(j['items']! as List).skip(1)]};
    expect(JamState.tryParse(withRep)!.toJson(), stateJson());
  });

  test('a command this version does not know is not parsed: null, not a crash', () {
    expect(JamCommand.tryParse({'cmd': 'repeat', 'mode': 'one'}), isNull);
    expect(JamCommand.tryParse({'cmd': 'setRepeat'}), isNull);
    expect(JamCommand.tryParse({'mode': 'one'}), isNull);
    expect(JamCommand.tryParse('play'), isNull);
    // The commands of 1.9.0 still parse, with unknown keys beside them.
    expect(JamCommand.tryParse(const {'cmd': 'play', 'rep': 'one'})!.type, JamCommandType.play);
  });

  test('rep: an optional index, omitted when off; any other value is off', () {
    for (final r in [JamRepeat.all, JamRepeat.one]) {
      final j = {...stateJson(), 'rep': r.index};
      expect(JamState.tryParse(j)!.rep, r);
      expect(JamState.tryParse(j)!.toJson(), j);
    }
    for (final bad in [0, 3, -1, 'all', null]) {
      expect(JamState.tryParse({...stateJson(), 'rep': bad})!.toJson(), stateJson(), reason: '$bad');
    }
  });

  test('shuffle and repeat go round the wire; a malformed one is not a command', () {
    for (final c in const [JamCommand.shuffle(42), JamCommand.repeat(JamRepeat.one)]) {
      expect(JamCommand.tryParse(c.toJson())!.toJson(), c.toJson());
    }
    expect(JamCommand.tryParse(const {'cmd': 'shuffle'}), isNull);
    expect(JamCommand.tryParse(const {'cmd': 'repeat', 'rep': 9}), isNull);
    // After every 1.9.0 command: an older host refuses them, nothing else moves.
    expect(JamCommandType.values.skip(JamCommandType.continueOnPhone.index + 1), [JamCommandType.shuffle, JamCommandType.repeat]);
  });
}
