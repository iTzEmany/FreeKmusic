import '../../data/repositories/track_kinds.dart';
import 'dart:convert';
import 'dart:io';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart' show Track;
import '../../core/online/yt_types.dart' show ytResultFromJson, ytResultToJson;
import '../online/catalog/ytm_radio_parser.dart' show RadioKind;
import '../shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'daylist_builder.dart';
import '../../core/files/atomic_file.dart';

/// Name of the saved daylist in the data folder.
const daylistFileName = 'daylist.json';

/// The daylist of the current slot on disk (D-474): reopening the app in the
/// same slot gives the same one, without computing it or asking the network.
/// [key] says what it was made with (slots and mood table), [until] is when
/// its slot ends; anything else means the saved one is stale.
class DaylistStore {
  DaylistStore(this.file);

  final Future<File> Function() file;

  /// How many daylists the `recent` history keeps (newest first).
  static const recentKept = 5;

  /// Not saved: a [DaylistResult.tooFew] one (it is cheap to work out again).
  Future<void> save({
    required String key,
    required DateTime until,
    required DaylistResult result,
  }) async {
    final ownIds = [
      for (final i in result.items)
        if (i.track != null) i.track!.id,
    ];
    final json = jsonEncode({
      'recent': [
        for (final s in [ownIds.toSet(), ...await recent()].take(recentKept))
          s.toList(),
      ],
      'key': key,
      'until': until.millisecondsSinceEpoch,
      'slot': result.slotIndex,
      'genres': result.genres,
      'items': [
        for (final i in result.items)
          if (i.track != null)
            {'t': i.track!.id}
          else
            {
              'r': ytResultToJson(i.suggestion!.result),
              's': i.suggestion!.seedTitle,
              'k': i.suggestion!.kind.index,
            },
      ],
    });
    try {
      final f = await file();
      await writeAtomic(f, utf8.encode(json));
    } on IOException catch (e, st) {
      AppLog.w('daylist not saved', e, st);
    }
  }

  /// The saved daylist when it was made with [key] and ends at [until]; null
  /// when there is none, it is stale or unreadable, or too many of its songs
  /// are gone from the library. [tracksOf] reads library songs by id (in order).
  Future<DaylistResult?> load({
    required String key,
    required DateTime until,
    required Future<List<Track>> Function(List<int> ids) tracksOf,
  }) async {
    try {
      final f = await file();
      if (!await f.exists()) return null;
      final j = jsonDecode(await f.readAsString());
      if (j is! Map ||
          j['key'] != key ||
          j['until'] != until.millisecondsSinceEpoch) {
        return null;
      }
      final slot = j['slot'], rawItems = j['items'];
      if (slot is! int || rawItems is! List) {
        throw const FormatException('bad daylist file');
      }
      final ids = [
        for (final i in rawItems)
          if (i is Map && i['t'] is int) i['t'] as int,
      ];
      final byId = {
        for (final t in await tracksOf(ids))
          if (isLibraryTrack(t) && !t.missing && !t.ignored) t.id: t,
      };
      final items = <DaylistItem>[];
      for (final i in rawItems) {
        if (i is! Map) continue;
        final track = i['t'] is int ? byId[i['t']] : null;
        final r = ytResultFromJson(i['r']);
        if (track != null) {
          items.add(DaylistItem.own(track));
        } else if (r != null &&
            i['s'] is String &&
            i['k'] is int &&
            i['k'] >= 0 &&
            i['k'] < RadioKind.values.length) {
          items.add(
            DaylistItem.suggested(
              SuggestionCandidate(
                r,
                i['s'] as String,
                RadioKind.values[i['k'] as int],
              ),
            ),
          );
        }
      }
      if (items.length < DaylistBuilder.minTracks) return null;
      return DaylistResult(
        slotIndex: slot,
        items: items,
        genres: [
          for (final g
              in (j['genres'] is List ? j['genres'] as List : const []))
            '$g',
        ],
        tooFew: false,
      );
    } on Object catch (e, st) {
      AppLog.w('daylist file unreadable, made again', e, st);
      return null;
    }
  }

  /// Library song ids of the saved daylist, whatever its slot (for a media browser).
  Future<List<int>> trackIds() async {
    try {
      final f = await file();
      if (!await f.exists()) return const [];
      final j = jsonDecode(await f.readAsString());
      final items = j is Map ? j['items'] : null;
      return [
        if (items is List)
          for (final i in items)
            if (i is Map && i['t'] is int) i['t'] as int,
      ];
    } on Object catch (e, st) {
      AppLog.w('daylist file unreadable for the browser', e, st);
      return const [];
    }
  }

  /// Own song ids of the last daylists, newest first, at most [recentKept]
  /// sets. A missing or malformed field reads as empty.
  Future<List<Set<int>>> recent() async {
    try {
      final f = await file();
      if (!await f.exists()) return const [];
      final j = jsonDecode(await f.readAsString());
      final r = j is Map ? j['recent'] : null;
      if (r is! List) return const [];
      return [
        for (final s in r.take(recentKept))
          if (s is List) {for (final id in s) if (id is int) id},
      ];
    } on Object catch (e, st) {
      AppLog.w('daylist history unreadable', e, st);
      return const [];
    }
  }

  /// Removes the saved daylist. With [keepRecent] the file keeps only the
  /// `recent` history (a new daylist must avoid what it replaces); by default
  /// everything goes (the user wiped the app data).
  Future<void> clear({bool keepRecent = false}) async {
    try {
      final past = keepRecent ? await recent() : const <Set<int>>[];
      final f = await file();
      if (past.isNotEmpty) {
        await writeAtomic(
          f,
          utf8.encode(jsonEncode({'recent': [for (final s in past) s.toList()]})),
        );
      } else if (await f.exists()) {
        await f.delete();
      }
    } on IOException catch (e, st) {
      AppLog.w('daylist file not removed', e, st);
    }
  }
}
