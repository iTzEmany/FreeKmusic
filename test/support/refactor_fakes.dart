// Fakes of the album/Daylist/import/devices screens, shared by the 200 % and
// accessibility tests and by test_shots/scope_shots_test.dart.
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_remote_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier;
import 'package:codecore/services/import/import_diff.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/remote/jam_bridge.dart' show JamBridgeStatus;
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/trusted_devices.dart';

class FakeDaylist extends DaylistNotifier {
  FakeDaylist(this.value);
  final DaylistState value;
  @override
  Future<DaylistState?> build() async => value;
}

class FakeHub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(active: true, peers: [
        Peer(id: 'a', name: 'Pc di Anna', host: '10.0.0.2', port: 1, platform: 'linux'),
      ]);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class FakeTrusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'a', name: 'Pc di Anna', fingerprint: 'a1f309bc77d24e10', pairedAt: 1700000000000, mine: true),
        const TrustedDevice(id: 'b', name: 'Tablet di casa', fingerprint: 'b2f309bc77d24e10', pairedAt: 1700086400000),
      ]);
}

class FakeContinue extends ContinueController {
  @override
  ContinueState build() => const ContinueState(peers: [
        ContinuePeer(
          peer: Peer(id: 'a', name: 'Pc di Anna', host: '10.0.0.2', port: 1, platform: 'linux'),
          capable: true,
          reachable: true,
          nowPlaying: ContinueNowPlaying(title: 'Instant Crush', artist: 'Daft Punk', playing: true),
        ),
        ContinuePeer(
          peer: Peer(id: 'b', name: 'Tablet di casa', host: '10.0.0.3', port: 1, platform: 'android'),
          capable: true,
          reachable: false,
          nowPlaying: null,
        ),
      ], listeningOnId: null, listeningOnName: null, busy: false);
  @override
  Future<void> refresh({bool poll = false}) async {}
}

class FakeJam extends JamController {
  @override
  JamUiState build() => const JamUiState(
        phase: JamPhase.active,
        role: JamRole.host,
        peerName: 'Telefono di Anna',
        peerId: 'peer',
        jam: JamState(
          version: 3,
          items: [
            JamItem(id: 1, ownerDeviceId: 'host', title: 'Futura', ext: 'mp3', artist: 'Lucio Dalla', durationMs: 180000),
            JamItem(id: 2, ownerDeviceId: 'peer', title: 'Get Lucky', ext: 'mp3', artist: 'Daft Punk', durationMs: 248000),
            JamItem(id: 3, ownerDeviceId: 'p2', title: 'Sinnerman', ext: 'mp3', artist: 'Nina Simone', durationMs: 622000),
            JamItem(id: 4, ownerDeviceId: 'host', title: 'Comfortably Numb', ext: 'mp3', artist: 'Pink Floyd', durationMs: 382000),
          ],
          participants: [
            JamParticipant(id: 'peer', name: 'Telefono di Anna'),
            JamParticipant(id: 'p2', name: 'Tablet di Marco'),
          ],
          currentIndex: 0,
          playing: true,
          hostDeviceId: 'host',
          outputDeviceId: 'host',
          outputDeviceIds: ['host', 'peer'],
        ),
      );
  @override
  bool get queueFull => false;
  @override
  Future<void> invite() async {}
  @override
  Future<void> stopInviting() async {}
}

class FakeNoJam extends JamController {
  @override
  JamUiState build() => const JamUiState();
}

class FakeBridge extends JamBridgeNotifier {
  @override
  JamBridgeState build() => const JamBridgeState(on: true, status: JamBridgeStatus.up);
  @override
  String? currentQr() => 'CCJ1:test-invito-jam-di-esempio';
  @override
  String? get code => 'ABCD-EFGH';
  @override
  DateTime? get codeExpiresAt => DateTime.now().add(const Duration(seconds: 25));
  @override
  Future<void> startCode() async {}
  @override
  void stopCode() {}
}

class FakeImport implements PlaylistImportService {
  @override
  Future<void> recoverAfterRestart() async {}
  @override
  Future<ImportDiff> previewSync(ImportedPlaylist csv, int playlistId) async => ImportDiff(
      added: csv.name == 'In macchina'
          ? const [
              ImportRow(index: 0, title: 'Azzurro', artists: ['Adriano Celentano']),
              ImportRow(index: 1, title: 'Caruso', artists: ['Lucio Dalla']),
            ]
          : const []);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

