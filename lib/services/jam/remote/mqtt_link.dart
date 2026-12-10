import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../../../core/app_log.dart';
import 'broker_entry.dart';
import 'jam_wire.dart';

/// A message that came back from the broker.
typedef MqttIncoming = ({String topic, Uint8List payload});

/// Connects [link] to [b]. [quick]: half timeout, and a first failure is retried at once
/// on the same broker (a slow first TLS handshake on a weak link); [onRetry] logs that
/// first failure. A failure while [stopped] is rethrown without retrying.
Future<void> connectWithQuickRetry(
  MqttLink link,
  BrokerEntry b, {
  required bool quick,
  required bool Function() stopped,
  required void Function(Object e, StackTrace st) onRetry,
}) async {
  try {
    await link.connect(b, timeoutFactor: quick ? 0.5 : 1);
  } on Object catch (e, st) {
    if (!quick || stopped()) rethrow;
    onRetry(e, st);
    await link.connect(b, timeoutFactor: 0.5);
  }
}

/// The small slice of MQTT the remote Jam needs. Faked in tests.
abstract class MqttLink {
  /// Throws when the broker cannot be reached or refuses (bad certificate included).
  /// [timeoutFactor] shortens the wait (0.5: two attempts fit in one's time).
  Future<void> connect(BrokerEntry broker, {double timeoutFactor = 1});
  void subscribe(String topic);
  void unsubscribe(String topic);
  void publish(String topic, Uint8List bytes, {bool retain = false});

  /// Broadcast, owned by the link: it survives reconnections.
  Stream<MqttIncoming> get messages;

  /// Fires when an established connection is lost (not on our own `disconnect`).
  Stream<void> get onDisconnected;
  bool get connected;
  void disconnect();

  /// Disconnects and closes the streams for good (F-117).
  void dispose();
}

/// Runs async jobs one after the other (F-1314): a job starts when the previous ended,
/// whether it succeeded or failed.
class SerialGate {
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() job) {
    final r = _tail.then((_) => job());
    _tail = r.then((_) {}, onError: (_) {}); // the caller of `r` gets the error
    return r;
  }
}

/// A broker message, or null when it is over the envelope cap: checked on the raw
/// length before any copy or decoding (F-117).
MqttIncoming? incomingFrom(String topic, List<int> p) =>
    p.length > JamWire.maxEnvelope ? null : (topic: topic, payload: Uint8List.fromList(p));

/// Random 20-character client id, new at every connection (R-133).
String randomClientId([Random? rng]) {
  final r = rng ?? Random.secure();
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return String.fromCharCodes([
    for (var i = 0; i < 20; i++) chars.codeUnitAt(r.nextInt(chars.length)),
  ]);
}

class MqttClientLink implements MqttLink {
  MqttClientLink({this.timeout = const Duration(seconds: 8)});

  final Duration timeout;
  MqttServerClient? _c;
  StreamSubscription<void>? _updates;
  final _msgs = StreamController<MqttIncoming>.broadcast();
  final _disc = StreamController<void>.broadcast();

  final _gate = SerialGate();
  bool _disposed = false;

  @override
  Future<void> connect(BrokerEntry b, {double timeoutFactor = 1}) =>
      _gate.run(() => _connect(b, timeoutFactor));

  Future<void> _connect(BrokerEntry b, double timeoutFactor) async {
    if (_disposed) throw StateError('MQTT link disposed'); // dispose is terminal
    final timeout = this.timeout * timeoutFactor;
    _updates?.cancel();
    _c?.disconnect();
    final id = randomClientId();
    final c =
        MqttServerClient.withPort(b.host, id, b.port, maxConnectionAttempts: 1)
          ..secure = b.tls
          ..securityContext = SecurityContext
              .defaultContext // R-129: onBadCertificate stays null
          ..keepAlivePeriod = 30
          ..disconnectOnNoResponsePeriod =
              10 // a silently dead socket fires onDisconnected
          ..autoReconnect = false
          ..logging(on: false)
          ..setProtocolV311()
          ..connectionTimeout = timeout.inMilliseconds ~/ 2
          ..connectTimeoutPeriod = timeout.inMilliseconds ~/ 2
          ..connectionMessage = MqttConnectMessage()
              .withClientIdentifier(id)
              .startClean();
    _c = c;
    c.onDisconnected = () {
      if (identical(c, _c) &&
          c.connectionStatus?.disconnectionOrigin ==
              MqttDisconnectionOrigin.unsolicited) {
        if (!_disc.isClosed) _disc.add(null);
      }
    };
    // The socket's `done` error is never listened to by mqtt_client: catch it in a guarded zone.
    final done = Completer<MqttClientConnectionStatus?>();
    runZonedGuarded(
      () => c.connect().then(done.complete, onError: done.completeError),
      (e, st) => AppLog.w('mqtt socket', e, st),
    );
    try {
      final st = await done.future.timeout(timeout); // safety net
      if (st?.state != MqttConnectionState.connected) {
        throw StateError('MQTT refused: ${st?.returnCode}');
      }
      _updates = c.updates!.expand((l) => l).listen((m) {
        final p = (m.payload as MqttPublishMessage).payload.message;
        final msg = incomingFrom(m.topic, p);
        if (msg == null) {
          AppLog.w('mqtt: payload over the cap dropped (${p.length} bytes)');
        } else if (!_msgs.isClosed) {
          _msgs.add(msg);
        }
      });
    } on Object {
      c.disconnect();
      rethrow;
    }
  }

  /// The live client, or a clear [StateError] (F-1313) instead of a null-check crash.
  MqttServerClient get _client {
    final c = _c;
    if (c == null || !connected) throw StateError('MQTT not connected');
    return c;
  }

  @override
  void subscribe(String topic) {
    if (topic.contains('#') || topic.contains('+')) {
      throw ArgumentError.value(topic, 'topic', 'wildcards are not allowed');
    }
    _client.subscribe(topic, MqttQos.atLeastOnce);
  }

  @override
  void unsubscribe(String topic) => _c?.unsubscribe(topic);

  @override
  void publish(String topic, Uint8List bytes, {bool retain = false}) {
    final b = MqttClientPayloadBuilder();
    b.payload!.addAll(bytes);
    _client.publishMessage(topic, MqttQos.atLeastOnce, b.payload!, retain: retain);
  }

  @override
  Stream<MqttIncoming> get messages => _msgs.stream;

  @override
  Stream<void> get onDisconnected => _disc.stream;

  @override
  bool get connected =>
      _c?.connectionStatus?.state == MqttConnectionState.connected;

  @override
  void disconnect() {
    _updates?.cancel();
    _c?.disconnect();
  }

  @override
  void dispose() {
    _disposed = true;
    disconnect();
    _msgs.close();
    _disc.close();
  }
}
