import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import '../../core/pending_writes.dart';
import '../../core/podcast/episode_details.dart';
import '../../core/podcast/podcast_models.dart';

/// What the feed said about one episode beyond its database row.
class StoredEpisodeInfo {
  const StoredEpisodeInfo({this.chapters = const [], this.chaptersUrl, this.links = const []});

  /// The inline chapters of the feed.
  final List<EpisodeChapter> chapters;
  final String? chaptersUrl;
  final List<EpisodeLink> links;
}

/// Small JSON files beside the database (no schema step): `<dir>/<podcast>.json` for what the last refresh
/// said, `<dir>/<podcast>/<sha1 guid>.json` for a downloaded chapters file. Remade by the next refresh or
/// the next opening; not in the backup, not synced. One operation at a time.
class EpisodeInfoStore {
  EpisodeInfoStore(this._dir);

  final Future<String> Function() _dir;
  Future<void> _tail = Future.value();

  /// Removed in this run (ids are never reused): a late refresh or download writes nothing.
  final _gone = <int>{};
  bool _swept = false;

  Future<T> _queued<T>(Future<T> Function() op) {
    final done = _tail.then((_) => op());
    _tail = done.then<void>((_) {}, onError: (Object _) {});
    return done;
  }

  /// A feed was read: its extras replace the old ones; episodes that left the feed but are still in
  /// [known] keep theirs, the others are cleaned. Does not wait; failures are logged.
  void feedRead(int podcastId, List<PodcastEpisodeInfo> feed, Set<String> known) => PendingWrites.track(
    _queued(() async {
      if (!_gone.contains(podcastId)) await _write(podcastId, feed, known);
    }),
    'episode info of podcast $podcastId',
  );

  /// Once per run: deletes what belongs to no podcast. [alive] is asked in turn with the writes.
  void sweep(Future<Set<int>> Function() alive) {
    if (_swept) return;
    _swept = true;
    PendingWrites.track(
      _queued(() async {
        final dir = Directory(await _dir());
        if (!await dir.exists()) return;
        final ids = await alive();
        await for (final f in dir.list()) {
          final id = int.tryParse(p.basenameWithoutExtension(f.path));
          if (id != null && !ids.contains(id)) await f.delete(recursive: true);
        }
      }),
      'episode info sweep',
    );
  }

  /// The podcast is gone.
  Future<void> forget(int podcastId) => _queued(() async {
    _gone.add(podcastId);
    try {
      final dir = await _dir();
      final file = File(p.join(dir, '$podcastId.json'));
      if (await file.exists()) await file.delete();
      final chapters = Directory(p.join(dir, '$podcastId'));
      if (await chapters.exists()) await chapters.delete(recursive: true);
    } on Object catch (e, st) {
      AppLog.w('episode info of podcast $podcastId not deleted', e, st);
    }
  });

  /// What the feed said about [guid], or null.
  Future<StoredEpisodeInfo?> read(int podcastId, String guid) => _queued(() async {
    final e = (await _index(await _dir(), podcastId))[guid];
    if (e is! Map) return null;
    return StoredEpisodeInfo(
      chapters: _chapters(e['c']),
      chaptersUrl: e['u'] is String ? e['u'] as String : null,
      links: [
        if (e['l'] is List)
          for (final l in e['l'] as List)
            if (l case [final String text, final String url]) EpisodeLink(text, url),
      ],
    );
  });

  /// The copy of the chapters file at [url], or null when there is none (or the address changed).
  Future<List<EpisodeChapter>?> readChapters(int podcastId, String guid, String url) => _queued(() async {
    final m = await _json(_chaptersFile(await _dir(), podcastId, guid));
    return m != null && m['u'] == url ? _chapters(m['c']) : null;
  });

  Future<void> writeChapters(int podcastId, String guid, String url, List<EpisodeChapter> chapters) =>
      _queued(() async {
        if (_gone.contains(podcastId)) return;
        try {
          final file = _chaptersFile(await _dir(), podcastId, guid);
          await file.parent.create(recursive: true);
          await writeAtomic(file, utf8.encode(jsonEncode({'u': url, 'c': _encode(chapters)})));
        } on Object catch (e, st) {
          AppLog.w('chapters copy not written', e, st);
        }
      });

  static String _name(String guid) => '${sha1.convert(utf8.encode(guid))}.json';

  static File _chaptersFile(String dir, int podcastId, String guid) =>
      File(p.join(dir, '$podcastId', _name(guid)));

  static List<Object> _encode(List<EpisodeChapter> chapters) => [
    for (final c in chapters) [c.start.inMilliseconds, c.title],
  ];

  static List<EpisodeChapter> _chapters(Object? raw) => [
    if (raw is List)
      for (final c in raw)
        if (c case [final int ms, final String title]) EpisodeChapter(Duration(milliseconds: ms), title),
  ];

  static Future<Map<String, Object?>?> _json(File file) async {
    try {
      if (!await file.exists()) return null;
      final doc = await _decode(await file.readAsString());
      return doc is Map<String, Object?> ? doc : null;
    } on Object catch (e, st) {
      AppLog.w('episode info unreadable: ${p.basename(file.path)}', e, st);
      return null;
    }
  }

  /// A long feed makes a file of megabytes: not decoded on the UI isolate.
  static Future<Object?> _decode(String text) async =>
      text.length < 200000 ? jsonDecode(text) : await Isolate.run(() => jsonDecode(text));

  static Future<List<int>> _bytes(Map<String, Object?> doc) async =>
      doc.length < 500 ? utf8.encode(jsonEncode(doc)) : await Isolate.run(() => utf8.encode(jsonEncode(doc)));

  static Future<Map<String, Object?>> _index(String dir, int podcastId) async =>
      await _json(File(p.join(dir, '$podcastId.json'))) ?? <String, Object?>{};

  Future<void> _write(int podcastId, List<PodcastEpisodeInfo> feed, Set<String> known) async {
    final dir = await _dir();
    final file = File(p.join(dir, '$podcastId.json'));
    final old = await _index(dir, podcastId);
    final inFeed = {for (final e in feed) e.guid};
    final next = <String, Object?>{
      for (final e in old.entries)
        if (!inFeed.contains(e.key) && known.contains(e.key)) e.key: e.value,
      for (final e in feed)
        if (e.chapters.isNotEmpty || e.chaptersUrl != null || e.links.isNotEmpty)
          e.guid: {
            if (e.chapters.isNotEmpty) 'c': _encode(e.chapters),
            'u': ?e.chaptersUrl,
            if (e.links.isNotEmpty) 'l': [for (final l in e.links) [l.text, l.url]],
          },
    };
    if (next.isNotEmpty) {
      await file.parent.create(recursive: true);
      await writeAtomic(file, await _bytes(next));
    } else if (await file.exists()) {
      await file.delete();
    }
    final chapters = Directory(p.join(dir, '$podcastId'));
    if (!await chapters.exists()) return;
    final keep = {for (final g in {...inFeed, ...known}) _name(g)};
    await for (final f in chapters.list()) {
      if (f is File && !keep.contains(p.basename(f.path))) await f.delete();
    }
  }
}
