import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_request_list.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

final jamTestNow = DateTime(2026, 1, 1, 12);

JamRequest jamTestRequest(String id, {String? name, bool friend = false, bool remote = false, int ago = 0, String? from}) => JamRequest(
      id: id,
      fromId: 'from-${from ?? id}',
      fromName: name ?? id,
      fromHost: '10.0.0.2',
      fromPort: 1,
      token: 'tttttttt',
      receivedAt: jamTestNow.subtract(Duration(seconds: ago)),
      friend: friend,
      remote: remote,
      ttl: remote ? jamRemoteRequestTtl : jamRequestTtl,
    );

/// The list without a host: answers are recorded and leave the list.
class FakeRequestList extends JamRequestListNotifier {
  FakeRequestList(this.initial);
  final List<JamRequest> initial;
  final log = <String>[];

  @override
  JamRequestList build() => _read(initial);

  static JamRequestList _read(List<JamRequest> r) =>
      (requests: r, waiting: r.where((r) => r.status == JamRequestStatus.pending).length);

  void show(List<JamRequest> r) => state = _read(r);

  void _answer(String what, JamRequest r) {
    log.add('$what ${r.id}');
    show([for (final x in state.requests) if (x.id != r.id) x]);
  }

  @override
  Future<void> accept(JamRequest r) async => _answer('accept', r);
  @override
  Future<void> acceptAlways(JamRequest r) async => _answer('always', r);
  @override
  void decline(JamRequest r) => _answer('decline', r);
  @override
  void suspend(JamRequest r, Duration? duration) => _answer('suspend ${duration?.inMinutes}', r);
  @override
  void block(JamRequest r) => _answer('block', r);
}

/// A Jam in the state the test wants; [starting] is another accept in progress.
class FakeRequestsJam extends JamController {
  FakeRequestsJam([this.initial = const JamUiState()]);
  final JamUiState initial;
  bool starting = false;

  @override
  JamUiState build() => initial;

  @override
  bool get hostStarting => starting;
}

JamUiState jamTestHosting([int people = 1]) => JamUiState(
      phase: JamPhase.active,
      role: JamRole.host,
      jam: JamState(
        hostDeviceId: 'host',
        outputDeviceId: 'host',
        participants: [
          const JamParticipant(id: 'host', name: 'Host'),
          for (var i = 1; i < people; i++) JamParticipant(id: 'p$i', name: 'P$i'),
        ],
      ),
    );

List<Override> jamRequestOverrides(FakeRequestList list, FakeRequestsJam jam, {DateTime Function()? now}) => [
      jamRequestListProvider.overrideWith(() => list),
      jamProvider.overrideWith(() => jam),
      jamClockProvider.overrideWithValue(now ?? () => jamTestNow),
    ];
