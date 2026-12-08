import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:metadata_god/metadata_god.dart' as mg;

import '../../core/app_log.dart';
import 'metadata_god_init.dart';
import 'mp3_length.dart';
import '../../core/tags/tag_reader.dart';

/// The Rust (lofty) side: injectable so tests run without the native library.
typedef LoftyRead = Future<mg.Metadata> Function(String path);
typedef LoftyIds = Future<mg.TrackIds> Function(String path);

Future<mg.Metadata> _loftyRead(String path) async {
  await ensureMetadataGod();
  return mg.MetadataGod.readMetadata(file: path);
}

Future<mg.TrackIds> _loftyIds(String path) async {
  await ensureMetadataGod();
  return mg.readIds(path: path);
}

/// The one reader of the ISRC and MusicBrainz id in a file's tags (ISRC
/// normalised, blanks null). [read] is injectable for tests.
Future<({String? isrc, String? mbid})> readTrackIds(String path, {LoftyIds? read}) async {
  final ids = await (read ?? _loftyIds)(path);
  final mbid = ids.mbid?.trim();
  return (isrc: normalizeIsrc(ids.isrc), mbid: mbid == null || mbid.isEmpty ? null : mbid);
}

class AudioMetadataTagReader implements TagReader {
  const AudioMetadataTagReader({this.loftyRead, this.loftyIds});

  final LoftyRead? loftyRead;
  final LoftyIds? loftyIds;

  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async {
    var info = const TagInfo();
    try {
      // Off the UI thread; TagInfo holds only strings, numbers and bytes.
      info = await Isolate.run(() => _parse(path, withCover));
    } on Object catch (e, st) {
      // e.g. a date like "20151119" breaks the parser: lofty reads the basics.
      AppLog.w('tag read failed: $path', e, st);
      info = await _fallback(path, withCover);
    }
    if (info.failed) return info;
    // lofty cannot read these; skip instead of logging a warning per file.
    if (path.toLowerCase().endsWith('.webm')) return info;
    try {
      final ids = await readTrackIds(path, read: loftyIds);
      info = info.withIds(isrc: info.isrc ?? ids.isrc, mbid: ids.mbid);
    } on Object catch (e, st) {
      AppLog.w('ids read failed: $path', e, st);
    }
    return info;
  }

  Future<TagInfo> _fallback(String path, bool withCover) async {
    try {
      final m = await (loftyRead ?? _loftyRead)(path);
      final ms = m.durationMs?.round();
      final pic = withCover ? m.picture : null;
      final genres = splitGenres([m.genre]);
      return TagInfo(
        title: _clean(m.title),
        artist: _clean(m.artist),
        albumArtist: _clean(m.albumArtist),
        album: _clean(m.album),
        genre: genres.firstOrNull,
        genres: genres,
        trackNumber: m.trackNumber,
        discNumber: m.discNumber,
        year: (m.year ?? 0) >= 1000 && m.year! <= 2100 ? m.year : null,
        durationMs: (ms == null || ms <= 0) ? null : ms,
        coverBytes: pic?.data,
        coverMime: pic?.mimeType,
      );
    } on Object catch (e, st) {
      AppLog.w('lofty tag read failed: $path', e, st);
      return const TagInfo(failed: true);
    }
  }

  static TagInfo _parse(String path, bool withCover) {
    final m = readMetadata(File(path), getImage: withCover);
    final pic = m.pictures.isEmpty ? null : _bestPicture(m.pictures);
    final lame = path.toLowerCase().endsWith('.mp3') ? mp3Length(path) : null;
    final ms = lame?.ms ?? m.duration?.inMilliseconds;
    // The package reports the first frame's bitrate; with the real length it is the average.
    final br = lame?.bps ?? m.bitrate;
    final extras = _extras(path);
    final genres = splitGenres(m.genres);
    return TagInfo(
      title: _clean(m.title),
      artist: _clean(m.artist),
      albumArtist: _clean(m.albumArtist),
      album: _clean(m.album),
      genre: genres.firstOrNull,
      genres: genres,
      trackNumber: m.trackNumber,
      discNumber: m.discNumber,
      year: (m.year?.year ?? 0) > 0 ? m.year!.year : null,
      durationMs: (ms == null || ms <= 0) ? null : ms,
      // The package may report bps or kbps depending on the container.
      bitrateKbps: br == null || br <= 0
          ? null
          : (br >= 5000 ? br ~/ 1000 : br),
      sampleRateHz: m.sampleRate,
      coverBytes: pic?.bytes,
      coverMime: pic?.mimetype,
      replayGainDb: extras.$1,
      isrc: extras.$2,
    );
  }

  /// One parse for the extras: ReplayGain and ISRC (TSRC / Vorbis ISRC;
  /// m4a has none in the package).
  static (double?, String?) _extras(String path) {
    try {
      final tag = readAllMetadata(File(path), getImage: false);
      return switch (tag) {
        VorbisMetadata t => (
          parseReplayGain(
            t.replayGainTrackGain.isEmpty ? null : t.replayGainTrackGain.first,
          ),
          normalizeIsrc(t.isrc.firstOrNull),
        ),
        Mp3Metadata t => (
          parseReplayGain(
            t.customMetadata.entries
                .where((e) => e.key.toLowerCase() == 'replaygain_track_gain')
                .map((e) => e.value)
                .firstOrNull,
          ),
          normalizeIsrc(t.isrc),
        ),
        _ => (null, null),
      };
    } on Object catch (e, st) {
      AppLog.d('extra tags read skipped: $path', e, st);
      return (null, null);
    }
  }

  static Picture _bestPicture(List<Picture> pics) => pics.firstWhere(
    (p) => p.pictureType == PictureType.coverFront,
    orElse: () => pics.first,
  );

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
