// The asking side on the real controller: when it left, «Riprova», «Cerco la Jam…».
import 'dart:async';

import 'package:codecore/providers/jam_broker_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show deviceNameProvider;
import 'package:codecore/services/jam/jam_guest.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/remote/jam_crypto.dart';
import 'package:codecore/services/jam/remote/jam_invite.dart';
import 'package:codecore/services/jam/remote/remote_jam_guest.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Hub extends ShareHubNotifier {
  _Hub(this._host);
  final JamHost _host;
  @override
  ShareHubState build() => const ShareHubState();
  @override
  JamHost? get jamHost => _host;
  @override
  String? get deviceId => 'me';
  @override
  int? get port => 4000;
  @override
  Future<void> holdJam({bool remote = false}) async {}
  @override
  Future<void> releaseJam({bool remote = false}) async {}
}

class _Guest extends JamGuest {
  _Guest(JamHost local, this.joins) : super(local: local);
  final List<String> joins;
  @override
  Future<JamJoinOutcome> join({
    required String host,
    required int port,
    required String ownDeviceId,
    required String ownName,
    required int ownPort,
    Duration timeout = jamRequestTtl,
  }) async {
    joins.add(host);
    return JamJoinOutcome.expired;
  }
}

/// A remote join that waits for the test: published, then answered.
class _Remote implements RemoteJamGuest {
  final done = Completer<JamJoinOutcome>();
  final joining = Completer<void>();
  @override
  void Function()? onSent;
  @override
  Future<JamJoinOutcome> join(JamInvite invite, {required String ownDeviceId, required String ownName}) {
    joining.complete();
    return done.future;
  }

  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late JamHost host;
  late ProviderContainer c;
  late _Remote remote;
  var now = DateTime(2026, 6, 1, 12);

  setUp(() async {
    now = DateTime(2026, 6, 1, 12);
    host = JamHost(deviceId: 'me', deviceName: 'PC');
    remote = _Remote();
    final crypto = await SodiumJamCrypto.create();
    c = ProviderContainer(overrides: [
      shareHubProvider.overrideWith(() => _Hub(host)),
      deviceNameProvider.overrideWithValue('PC'),
      jamCryptoProvider.overrideWith((_) async => crypto),
      remoteJamGuestFactoryProvider.overrideWithValue((_) => remote),
    ]);
    addTearDown(c.dispose);
  });
  tearDown(() => host.dispose());

  test('a request keeps when it left; «Riprova» sends it again, then the budget says wait', () async {
    final joins = <String>[];
    final jam = c.read(jamProvider.notifier)
      ..now = (() => now)
      ..guestFactory = (h) => _Guest(h, joins);
    await jam.request(const Peer(id: 'p', name: 'Tel', host: '10.0.0.2', port: 4000, platform: 'android'));
    expect(c.read(jamProvider).outcome, JamJoinOutcome.expired);
    expect(jam.requestSentAt, now);
    now = now.add(const Duration(seconds: 10));
    await jam.retryRequest();
    expect(joins, hasLength(2));
    expect(jam.requestSentAt, now);
    await jam.retryRequest();
    expect(joins, hasLength(2));
    expect(c.read(jamProvider).outcome, JamJoinOutcome.tooSoon);
  });

  test('a remote request is «searching» until it is published', () async {
    final jam = c.read(jamProvider.notifier)..now = (() => now);
    final asked = jam.requestRemote(const JamInvite(code: 'ABCDEFGH'));
    await remote.joining.future;
    expect(c.read(jamProvider).searching, isTrue);
    now = now.add(const Duration(seconds: 7));
    remote.onSent!();
    expect(c.read(jamProvider).searching, isFalse);
    expect(jam.requestSentAt, now, reason: 'the host has its minute from here');
    remote.done.complete(JamJoinOutcome.expired);
    await asked;
    expect(c.read(jamProvider).searching, isFalse);
  });
}
