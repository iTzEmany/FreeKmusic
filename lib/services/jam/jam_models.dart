import '../audio/audio_backend.dart' show Clip;

part 'jam_command_models.dart';

const maxJamItems = 200;

/// Places the automatic fill (feeder, host seed) leaves free for hand-made adds (D-264).
const jamManualSeats = 20;

/// Host included.
const maxJamParticipants = 5;

/// With several outputs playback starts this far in the future so that every
/// output can be in position when the Jam clock gets there.
const jamStartLeadMs = 1500;
const maxJamText = 200;
const jamExts = {
  'mp3', 'flac', 'wav', 'ogg', 'oga', 'opus', 'm4a', 'aac', 'aiff', 'aif',
  'wma', 'webm',
};

/// How the shared queue is ordered: the host's way (R-88) or turn by turn.
enum JamMode { host, together }

/// A track in the shared queue. The file stays on [ownerDeviceId].
class JamItem {
  const JamItem({
    required this.id,
    required this.ownerDeviceId,
    required this.title,
    this.artist,
    this.album,
    this.durationMs = 0,
    required this.ext,
    this.sizeBytes = 0,
    this.available = true,
    this.ref,
    this.videoId,
    this.inherited = false,
    this.suggested = false,
    this.partKey,
    this.trimStartMs,
    this.trimEndMs,
  });

  /// Assigned by the host; unique within a session.
  final int id;
  final String ownerDeviceId;
  final String title;
  final String? artist, album;
  final int durationMs;
  final String ext;
  final int sizeBytes;

  /// False once the owner became unreachable and nothing is cached.
  final bool available;

  /// Opaque key meaningful only to the owner (maps to a local file).
  final String? ref;

  /// Online track only: visible to everyone (the library `ref` is not).
  final String? videoId;

  /// Part of the host's seed queue: tracks added later are placed before it.
  final bool inherited;

  /// Picked by the owner's device because its part was empty (R-102).
  final bool suggested;

  /// Key of the item in its owner's part, set by the feeder; the reducer drops
  /// a duplicate add (same owner + key) and puts feeder items last in the
  /// sender's part. At most 64 characters.
  final String? partKey;

  /// The part of the file that plays (R-398), in file milliseconds; null = from the start / to the end.
  /// [durationMs] of a trimmed item is the length of that part, so every device shows the same timeline.
  final int? trimStartMs, trimEndMs;

  Clip? get clip => trimStartMs == null && trimEndMs == null
      ? null
      : Clip(startMs: trimStartMs ?? 0, endMs: trimEndMs);

  /// A YouTube track any output can download again by its video id.
  bool get selfFetchable => videoId != null && ref?.startsWith('yt:youtube:') == true;

  JamItem copyWith({int? id, bool? available, bool? inherited}) => JamItem(
        id: id ?? this.id,
        ownerDeviceId: ownerDeviceId,
        title: title,
        artist: artist,
        album: album,
        durationMs: durationMs,
        ext: ext,
        sizeBytes: sizeBytes,
        available: available ?? this.available,
        ref: ref,
        videoId: videoId,
        inherited: inherited ?? this.inherited,
        suggested: suggested,
        partKey: partKey,
        trimStartMs: trimStartMs,
        trimEndMs: trimEndMs,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'owner': ownerDeviceId,
        'title': title,
        if (artist != null) 'artist': artist,
        if (album != null) 'album': album,
        'dur': durationMs,
        'ext': ext,
        'size': sizeBytes,
        'ok': available,
        if (ref != null) 'ref': ref,
        if (videoId != null) 'vid': videoId,
        if (inherited) 'inh': true,
        if (suggested) 'sug': true,
        if (partKey != null) 'pk': partKey,
        if (trimStartMs != null) 'trimStartMs': trimStartMs,
        if (trimEndMs != null) 'trimEndMs': trimEndMs,
      };

  // A guest's ref/vid become a cache key and a yt-dlp URL: only plain ids pass.
  static final _refRe = RegExp(r'^(\d+|yt:(youtube|soundcloud):[A-Za-z0-9_-]{1,64})$');
  static final _vidRe = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
  static String? _valid(String? v, RegExp re) => v != null && re.hasMatch(v) ? v : null;

  /// Strict parser: returns null for anything malformed.
  static JamItem? tryParse(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], owner = j['owner'], title = j['title'], ext = j['ext'];
    if (id is! int || id < 0) return null;
    if (owner is! String || owner.isEmpty || owner.length > 64) return null;
    if (title is! String || title.isEmpty || title.length > maxJamText) {
      return null;
    }
    if (ext is! String || !jamExts.contains(ext.toLowerCase())) return null;
    String? opt(Object? v) =>
        v is String && v.isNotEmpty && v.length <= maxJamText ? v : null;
    final dur = j['dur'], size = j['size'];
    // Tolerant: anything but a sane pair of ints means the whole track, never an error.
    var ts = j['trimStartMs'], te = j['trimEndMs'];
    const day = 24 * 3600 * 1000; // a point past a day is garbage (a guest's value must not overflow the player)
    ts = ts is int && ts >= 0 && ts <= day ? ts : null;
    te = te is int && te > 0 && te <= day ? te : null;
    if (ts != null && te != null && te <= ts) ts = te = null;
    return JamItem(
      id: id,
      ownerDeviceId: owner,
      title: title.replaceAll(RegExp(r'[\x00-\x1f]'), ' '),
      artist: opt(j['artist']),
      album: opt(j['album']),
      durationMs: dur is int && dur >= 0 ? dur : 0,
      ext: ext.toLowerCase(),
      sizeBytes: size is int && size >= 0 ? size : 0,
      available: j['ok'] is bool ? j['ok'] as bool : true,
      ref: _valid(opt(j['ref']), _refRe),
      videoId: _valid(opt(j['vid']), _vidRe),
      inherited: j['inh'] == true,
      suggested: j['sug'] == true,
      partKey: opt(j['pk']) != null && (j['pk'] as String).length <= 64
          ? j['pk'] as String
          : null,
      trimStartMs: ts as int?,
      trimEndMs: te as int?,
    );
  }
}

/// A device taking part in the Jam. [host] is empty for the Jam host itself
/// ("the address you reached me at").
class JamParticipant {
  const JamParticipant({
    required this.id,
    required this.name,
    this.host = '',
    this.port = 0,
    this.remote = false,
  });

  final String id, name, host;
  final int port;

  /// Joined through the remote bridge: never an output, owns no files (R-157).
  final bool remote;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        if (remote) 'rem': true,
      };

  static JamParticipant? tryParse(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], name = j['name'], host = j['host'], port = j['port'];
    if (id is! String || id.isEmpty || id.length > 64) return null;
    if (name is! String || name.length > 60) return null;
    if (host is! String || host.length > 64) return null;
    if (port is! int || port < 0 || port > 65535) return null;
    return JamParticipant(
        id: id, name: name, host: host, port: port, remote: j['rem'] == true);
  }
}

class JamState {
  const JamState({
    this.version = 0,
    this.items = const [],
    this.participants = const [],
    this.currentIndex = -1,
    this.playing = false,
    this.positionMs = 0,
    this.positionAt = 0,
    this.volume = 1.0,
    required this.hostDeviceId,
    required this.outputDeviceId,
    this.outputDeviceIds = const [],
    this.nextItemId = 1,
    this.ended = false,
    this.mode = JamMode.host,
    this.speaker = false,
    this.speakerAwaySince,
    this.rep = JamRepeat.off,
  });

  final JamRepeat rep;

  final int version;
  final List<JamItem> items;
  final List<JamParticipant> participants;
  final int currentIndex;
  final bool playing;

  /// Position at [positionAt] (epoch ms, host clock). While playing the real
  /// position is `positionMs + (now - positionAt)`.
  final int positionMs, positionAt;
  final double volume;
  final String hostDeviceId, outputDeviceId;

  /// All outputs when more than one device plays (empty = just [outputDeviceId]).
  final List<String> outputDeviceIds;
  final int nextItemId;
  final bool ended;

  /// Absent or unknown in JSON means [JamMode.host] (old peers, R-106).
  final JamMode mode;

  /// A Bluetooth speaker plays for the host (JSON `spk`, absent = false).
  final bool speaker;

  /// Epoch ms (host clock) when the speaker disappeared; null = it is there.
  final int? speakerAwaySince;

  JamParticipant? participant(String id) =>
      participants.where((p) => p.id == id).firstOrNull;

  /// Name to show for a device id ("" when unknown).
  String nameOf(String id) => participant(id)?.name ?? '';

  JamItem? get current =>
      currentIndex >= 0 && currentIndex < items.length ? items[currentIndex] : null;

  /// Devices that play, never empty.
  List<String> get outputs =>
      outputDeviceIds.isEmpty ? [outputDeviceId] : outputDeviceIds;

  bool get synced => outputs.length > 1;

  int positionAtTime(int nowMs) {
    if (!playing || nowMs < positionAt) return positionMs;
    final p = positionMs + (nowMs - positionAt);
    return p < 0 ? 0 : p;
  }

  JamState copyWith({
    int? version,
    List<JamItem>? items,
    List<JamParticipant>? participants,
    int? currentIndex,
    bool? playing,
    int? positionMs,
    int? positionAt,
    double? volume,
    String? outputDeviceId,
    List<String>? outputDeviceIds,
    int? nextItemId,
    bool? ended,
    JamMode? mode,
    bool? speaker,
    int? speakerAwaySince,
    bool clearSpeakerAway = false,
    JamRepeat? rep,
  }) =>
      JamState(
        version: version ?? this.version,
        items: items ?? this.items,
        participants: participants ?? this.participants,
        currentIndex: currentIndex ?? this.currentIndex,
        playing: playing ?? this.playing,
        positionMs: positionMs ?? this.positionMs,
        positionAt: positionAt ?? this.positionAt,
        volume: volume ?? this.volume,
        hostDeviceId: hostDeviceId,
        outputDeviceId: outputDeviceId ?? this.outputDeviceId,
        outputDeviceIds: outputDeviceIds ?? this.outputDeviceIds,
        nextItemId: nextItemId ?? this.nextItemId,
        ended: ended ?? this.ended,
        mode: mode ?? this.mode,
        speaker: speaker ?? this.speaker,
        speakerAwaySince:
            clearSpeakerAway ? null : speakerAwaySince ?? this.speakerAwaySince,
        rep: rep ?? this.rep,
      );

  Map<String, Object?> toJson() => {
        'version': version,
        'items': [for (final i in items) i.toJson()],
        'participants': [for (final p in participants) p.toJson()],
        'current': currentIndex,
        'playing': playing,
        'pos': positionMs,
        'at': positionAt,
        'volume': volume,
        'host': hostDeviceId,
        'output': outputDeviceId,
        if (outputDeviceIds.isNotEmpty) 'outputs': outputDeviceIds,
        'next': nextItemId,
        'ended': ended,
        if (mode != JamMode.host) 'mode': mode.name,
        if (speaker) 'spk': true,
        if (speakerAwaySince != null) 'spkAway': speakerAwaySince,
        if (rep != JamRepeat.off) 'rep': rep.index,
      };

  static JamState? tryParse(Object? j) {
    if (j is! Map) return null;
    final version = j['version'], rawItems = j['items'], host = j['host'];
    final output = j['output'];
    if (version is! int || rawItems is! List) return null;
    if (host is! String || output is! String) return null;
    if (rawItems.length > maxJamItems) return null;
    final items = <JamItem>[];
    for (final r in rawItems) {
      final i = JamItem.tryParse(r);
      if (i == null) return null;
      items.add(i);
    }
    final rawPeople = j['participants'];
    final people = <JamParticipant>[];
    if (rawPeople is List) {
      if (rawPeople.length > maxJamParticipants) return null;
      for (final r in rawPeople) {
        final p = JamParticipant.tryParse(r);
        if (p == null) return null;
        people.add(p);
      }
    }
    final rawOutputs = j['outputs'];
    final outputs = <String>[];
    if (rawOutputs is List) {
      if (rawOutputs.length > maxJamParticipants) return null;
      for (final o in rawOutputs) {
        if (o is! String || o.isEmpty || o.length > 64) return null;
        outputs.add(o);
      }
    }
    final cur = j['current'];
    final vol = j['volume'];
    return JamState(
      version: version,
      items: items,
      participants: people,
      currentIndex: cur is int && cur >= -1 && cur < items.length ? cur : -1,
      playing: j['playing'] == true,
      positionMs: j['pos'] is int && (j['pos'] as int) >= 0 ? j['pos'] as int : 0,
      positionAt: j['at'] is int ? j['at'] as int : 0,
      volume: vol is num ? vol.toDouble().clamp(0.0, 1.0) : 1.0,
      hostDeviceId: host,
      outputDeviceId: output,
      outputDeviceIds: outputs,
      nextItemId: j['next'] is int ? j['next'] as int : items.length + 1,
      ended: j['ended'] == true,
      mode: j['mode'] == JamMode.together.name ? JamMode.together : JamMode.host,
      speaker: j['spk'] == true,
      speakerAwaySince: j['spk'] == true && j['spkAway'] is int && (j['spkAway'] as int) >= 0
          ? j['spkAway'] as int
          : null,
      rep: JamRepeat.values.where((r) => r.index == j['rep']).firstOrNull ?? JamRepeat.off,
    );
  }
}

enum JamError {
  forbidden,
  notFound,
  invalid,
  full,
  ended,
  // Last: with the speaker away, play/seek/next/jump/previous are refused.
  noSpeaker,
  // The command never reached the host (network failure); not a verdict of the host.
  unreachable,
}

class JamResult {
  const JamResult.ok(this.state) : error = null;
  const JamResult.fail(this.error) : state = null;

  final JamState? state;
  final JamError? error;
  bool get isOk => state != null;
}

/// What an add to the shared queue did: how many got in, and whether a full queue refused one (D-194).
typedef JamAddResult = ({int added, bool full});
const JamAddResult jamFullResult = (added: 0, full: true);
