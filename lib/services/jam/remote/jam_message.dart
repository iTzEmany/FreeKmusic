part of 'jam_wire.dart';

/// A message that passed every check (parse, don't validate): one subclass per
/// [JamMsg] type, with its fields already typed. Production code reads those
/// fields; [body], the JSON as it came on the wire, is for tests only.
sealed class JamMessage {
  const JamMessage(this.body);

  @visibleForTesting
  final Map<String, Object?> body;

  int get type;

  /// Set for the types that carry them (ACCEPT, STATE / CMD).
  JamState? get state => null;
  JamCommand? get command => null;

  /// Validated brokers of an ACCEPT, empty for the other types.
  List<BrokerEntry> get brokers => const [];
}

class JamAcceptMsg extends JamMessage {
  const JamAcceptMsg(
    super.body, {
    required this.state,
    required this.host,
    required this.name,
    required this.ak,
    required this.t,
    required this.brokers,
  });

  @override
  final JamState state;
  @override
  final List<BrokerEntry> brokers;
  final String host, name;

  /// The host's announce key (32 B, already decoded).
  final Uint8List ak;
  final int t;

  @override
  int get type => JamMsg.accept;
}

class JamStateMsg extends JamMessage {
  const JamStateMsg(super.body, {required this.state});

  @override
  final JamState state;

  @override
  int get type => JamMsg.state;
}

class JamResultMsg extends JamMessage {
  const JamResultMsg(super.body, {required this.req, this.v, this.err});

  final String req;

  /// The state version on success, else null.
  final int? v;

  /// The [JamError] name on failure, else null.
  final String? err;

  @override
  int get type => JamMsg.result;
}

class JamPingMsg extends JamMessage {
  const JamPingMsg(super.body, {required this.v, required this.t});

  final int v, t;

  @override
  int get type => JamMsg.ping;
}

class JamNoMsg extends JamMessage {
  const JamNoMsg(super.body, {required this.busy});

  /// `why` is `busy` (else `declined`).
  final bool busy;

  @override
  int get type => JamMsg.no;
}

class JamByeMsg extends JamMessage {
  const JamByeMsg(super.body, {required this.removed});

  /// `why` is `removed` (else `ended`).
  final bool removed;

  @override
  int get type => JamMsg.bye;
}

class JamTimeMsg extends JamMessage {
  const JamTimeMsg(super.body, {required this.t0, required this.t});

  final int t0, t;

  @override
  int get type => JamMsg.time;
}

class JamCmdMsg extends JamMessage {
  const JamCmdMsg(super.body, {required this.command, required this.req});

  @override
  final JamCommand command;
  final String req;

  @override
  int get type => JamMsg.cmd;
}

class JamGPingMsg extends JamMessage {
  const JamGPingMsg(super.body);

  @override
  int get type => JamMsg.gPing;
}

class JamSyncMsg extends JamMessage {
  const JamSyncMsg(super.body, {required this.v});

  final int v;

  @override
  int get type => JamMsg.sync;
}

class JamLeaveMsg extends JamMessage {
  const JamLeaveMsg(super.body);

  @override
  int get type => JamMsg.leave;
}

class JamFriendMsg extends JamMessage {
  const JamFriendMsg(super.body, {required this.ak});

  /// The guest's announce key (32 B, already decoded).
  final Uint8List ak;

  @override
  int get type => JamMsg.friend;
}

class JamGTimeMsg extends JamMessage {
  const JamGTimeMsg(super.body, {required this.t0});

  final int t0;

  @override
  int get type => JamMsg.gTime;
}
