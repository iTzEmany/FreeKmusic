part of 'jam_models.dart';

/// Repeat of the shared queue. On the wire `rep` is the index, omitted when off.
enum JamRepeat { off, all, one }

enum JamCommandType {
  add,
  remove,
  move,
  play,
  pause,
  seek,
  volume,
  setOutput,
  setOutputs,
  next,
  jump,
  trackEnded,
  end,
  // Last: an older host does not know it and answers `invalid` (R-95).
  previous,
  // After `previous` for the same reason: an older host answers `invalid`.
  setMode,
  // After `setMode`, same reason: an older host answers `invalid`.
  speakerAway,
  speakerBack,
  offerSpeaker,
  // After `offerSpeaker`, same reason: an older host answers `invalid`.
  continueOnPhone,
  // An older host refuses these two: LAN `invalid`, remote no answer.
  shuffle,
  repeat,
}

class JamCommand {
  const JamCommand._(this.type,
      {this.item,
      this.itemId,
      this.toIndex,
      this.positionMs,
      this.volume,
      this.deviceId,
      this.deviceIds,
      this.mode,
      this.seed,
      this.rep});

  const JamCommand.add(JamItem item) : this._(JamCommandType.add, item: item);
  const JamCommand.remove(int itemId)
      : this._(JamCommandType.remove, itemId: itemId);
  const JamCommand.move(int itemId, int toIndex)
      : this._(JamCommandType.move, itemId: itemId, toIndex: toIndex);
  const JamCommand.play() : this._(JamCommandType.play);
  const JamCommand.pause() : this._(JamCommandType.pause);
  const JamCommand.seek(int positionMs)
      : this._(JamCommandType.seek, positionMs: positionMs);
  const JamCommand.volume(double v) : this._(JamCommandType.volume, volume: v);
  const JamCommand.setOutput(String deviceId)
      : this._(JamCommandType.setOutput, deviceId: deviceId);
  const JamCommand.setOutputs(List<String> deviceIds)
      : this._(JamCommandType.setOutputs, deviceIds: deviceIds);
  const JamCommand.next() : this._(JamCommandType.next);
  const JamCommand.jump(int itemId) : this._(JamCommandType.jump, itemId: itemId);

  /// Sent by the output device when the current track finished by itself.
  const JamCommand.trackEnded(int itemId)
      : this._(JamCommandType.trackEnded, itemId: itemId);
  const JamCommand.end() : this._(JamCommandType.end);

  /// «Previous» decided by the host on its own state (D-215).
  const JamCommand.previous() : this._(JamCommandType.previous);

  /// Host only (D-184): switches the queue between host and together mode.
  const JamCommand.setMode(JamMode mode)
      : this._(JamCommandType.setMode, mode: mode);

  /// The speaker is gone: the host, or the guest that was the only output (D-220).
  const JamCommand.speakerAway() : this._(JamCommandType.speakerAway);

  /// Host only: the speaker is back; the Jam stays paused.
  const JamCommand.speakerBack() : this._(JamCommandType.speakerBack);

  /// A guest offers its own output while the speaker is away.
  const JamCommand.offerSpeaker() : this._(JamCommandType.offerSpeaker);

  /// Host only (D-263): stops waiting for the speaker and plays on the host's phone.
  const JamCommand.continueOnPhone() : this._(JamCommandType.continueOnPhone);

  /// Shuffles what is after the current track; the sender picks [seed].
  const JamCommand.shuffle(int seed) : this._(JamCommandType.shuffle, seed: seed);

  const JamCommand.repeat(JamRepeat rep) : this._(JamCommandType.repeat, rep: rep);

  final JamCommandType type;
  final int? seed;
  final JamRepeat? rep;
  final JamMode? mode;
  final JamItem? item;
  final int? itemId, toIndex, positionMs;
  final double? volume;
  final String? deviceId;
  final List<String>? deviceIds;

  Map<String, Object?> toJson() => {
        'cmd': type.name,
        if (item != null) 'item': item!.toJson(),
        if (itemId != null) 'itemId': itemId,
        if (toIndex != null) 'to': toIndex,
        if (positionMs != null) 'pos': positionMs,
        if (volume != null) 'volume': volume,
        if (deviceId != null) 'device': deviceId,
        if (deviceIds != null) 'devices': deviceIds,
        if (mode != null) 'mode': mode!.name,
        if (seed != null) 'seed': seed,
        if (rep != null) 'rep': rep!.index,
      };

  static JamCommand? tryParse(Object? j) {
    if (j is! Map) return null;
    final name = j['cmd'];
    if (name is! String) return null;
    final type = JamCommandType.values.where((t) => t.name == name).firstOrNull;
    if (type == null) return null;
    int? i(String k) => j[k] is int ? j[k] as int : null;
    switch (type) {
      case JamCommandType.add:
        final item = JamItem.tryParse(j['item']);
        return item == null ? null : JamCommand.add(item);
      case JamCommandType.remove:
        final id = i('itemId');
        return id == null ? null : JamCommand.remove(id);
      case JamCommandType.move:
        final id = i('itemId'), to = i('to');
        return id == null || to == null ? null : JamCommand.move(id, to);
      case JamCommandType.play:
        return const JamCommand.play();
      case JamCommandType.pause:
        return const JamCommand.pause();
      case JamCommandType.seek:
        final p = i('pos');
        return p == null ? null : JamCommand.seek(p);
      case JamCommandType.volume:
        final v = j['volume'];
        return v is num ? JamCommand.volume(v.toDouble()) : null;
      case JamCommandType.setOutput:
        final d = j['device'];
        return d is String && d.isNotEmpty && d.length <= 64
            ? JamCommand.setOutput(d)
            : null;
      case JamCommandType.setOutputs:
        final d = j['devices'];
        if (d is! List || d.isEmpty || d.length > maxJamParticipants) return null;
        final ids = <String>[];
        for (final e in d) {
          if (e is! String || e.isEmpty || e.length > 64) return null;
          ids.add(e);
        }
        return JamCommand.setOutputs(ids);
      case JamCommandType.next:
        return const JamCommand.next();
      case JamCommandType.jump:
        final id = i('itemId');
        return id == null ? null : JamCommand.jump(id);
      case JamCommandType.trackEnded:
        final id = i('itemId');
        return id == null ? null : JamCommand.trackEnded(id);
      case JamCommandType.end:
        return const JamCommand.end();
      case JamCommandType.previous:
        return const JamCommand.previous();
      case JamCommandType.setMode:
        final m = JamMode.values.where((e) => e.name == j['mode']).firstOrNull;
        return m == null ? null : JamCommand.setMode(m);
      case JamCommandType.speakerAway:
        return const JamCommand.speakerAway();
      case JamCommandType.speakerBack:
        return const JamCommand.speakerBack();
      case JamCommandType.offerSpeaker:
        return const JamCommand.offerSpeaker();
      case JamCommandType.continueOnPhone:
        return const JamCommand.continueOnPhone();
      case JamCommandType.shuffle:
        final seed = i('seed');
        return seed == null ? null : JamCommand.shuffle(seed);
      case JamCommandType.repeat:
        final r = JamRepeat.values.where((e) => e.index == j['rep']).firstOrNull;
        return r == null ? null : JamCommand.repeat(r);
    }
  }
}
