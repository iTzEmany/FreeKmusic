// Suggestions against the tempo and era filters (R-423), with a fake Deezer.
import 'dart:async';
import 'dart:math';

import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/daylist/daylist_lookup.dart';
import 'package:codecore/services/online/catalog/deezer_client.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart';
import 'package:dio/dio.dart' show CancelToken;
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show cand, slot, track;

/// Answers by URL; [requests] is what was asked.
class _Web implements WebClient {
  _Web(this.answer);

  final Object? Function(String url, Map<String, String>? query) answer;
  final requests = <String>[];

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    requests.add(url);
    return answer(url, query);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

final _now = DateTime(2026, 11, 9, 22, 30);

/// Own songs that are slow and from the 70s, so they pass every filter used here.
final _lib = [for (var i = 1; i <= 60; i++) track(i, 'jazz')];
final _sounds = {
  for (var i = 1; i <= 60; i++) i: (bpm: 80.0, level: 0, year: 1975, sung: true, langs: const ['it']),
};

DaylistConfig _config(DaylistFilters filters, {int share = 10}) {
  final d = DaylistConfig.defaults();
  return d.withSlot(slot, d.slots[slot].copyWith(prefer: {}, avoid: {}, sharePercent: share, filters: filters));
}

void main() {
  late int wanted;
  setUp(() => wanted = 0);

  DaylistSuggest radio(List<String> ids) => (seeds, want, accept, inQueue) async* {
    wanted = want;
    for (final id in ids) {
      final c = cand(id, 'New $id');
      if (accept(c)) yield c;
    }
  };

  Future<List<String>> suggested(
    DaylistFilters filters,
    DaylistSuggest suggest, {
    DaylistLookup? lookup,
    DateTime Function()? now,
  }) async {
    final r = await DaylistBuilder().build(
      DaylistInputs(
        config: _config(filters),
        now: now ?? () => _now,
        random: Random(1),
        library: _lib,
        sounds: _sounds,
        suggest: suggest,
        lookup: lookup,
      ),
    );
    return [for (final i in r.items) if (i.suggestion != null) i.suggestion!.result.id];
  }

  const slow = DaylistFilters(bpmMax: 90);

  test('a known BPM that breaks the filter is out, an unknown one stays; seeds are suitable songs', () async {
    final bpm = {'a': 80.0, 'b': 150.0};
    expect(
      await suggested(
        slow,
        radio(['a', 'b', 'c']),
        lookup: (c) async => c.result.id == 'c' ? null : (bpm: bpm[c.result.id], year: null),
      ),
      unorderedEquals(['a', 'c']),
    );
    expect(wanted, 10); // twice the 5 wanted
  });

  test('the era is checked too, and at most twice the wanted number is checked', () async {
    var checked = 0;
    expect(
      await suggested(
        const DaylistFilters(decades: {1970}),
        radio([for (var i = 0; i < 30; i++) 'x$i']),
        lookup: (c) async {
          checked++;
          return (bpm: null, year: 1999);
        },
      ),
      isEmpty,
    );
    expect(checked, 10);
  });

  test('no tempo or era filter: no check and nothing more asked', () async {
    for (final f in [const DaylistFilters(), const DaylistFilters(levels: {0}, sung: true, langs: {'it'})]) {
      var asked = 0;
      final got = await suggested(
        f,
        radio([for (var i = 0; i < 30; i++) 'x$i']),
        lookup: (_) async {
          asked++;
          return null;
        },
      );
      expect(asked, 0);
      expect(got, hasLength(5));
      expect(wanted, 5);
    }
  });

  test('after 20 s what was accepted stands', () async {
    var clock = _now;
    expect(
      await suggested(
        slow,
        radio(['a', 'b', 'c', 'd']),
        now: () => clock,
        lookup: (_) async {
          clock = clock.add(const Duration(seconds: 11));
          return null;
        },
      ),
      unorderedEquals(['a', 'b']),
    );
  });

  test('an error keeps the song without a check', () async {
    expect(
      await suggested(slow, radio(['a']), lookup: (_) async => throw const DeezerNetworkException('u')),
      ['a'],
    );
  });

  test('429: in without a check, and no more requests', () async {
    final web = _Web((_, _) => {'error': {'code': 4}});
    final dz = DeezerClient(web, now: () => _now);
    expect(
      await suggested(slow, radio(['a', 'b', 'c']), lookup: daylistDeezerLookup(dz)),
      unorderedEquals(['a', 'b', 'c']),
    );
    expect(web.requests, hasLength(1));
  });

  test('the lookup reads BPM and year of the matching Deezer track', () async {
    final web = _Web((url, _) {
      if (url.endsWith('/search')) {
        return {
          'data': [
            {'id': 5, 'title': 'Ta', 'duration': 200, 'artist': {'name': 'Band'}},
          ],
        };
      }
      return {'bpm': 84.4, 'release_date': '1978-03-01'};
    });
    final lookup = daylistDeezerLookup(DeezerClient(web, now: () => _now));
    expect(await lookup(cand('a', 'Band')), (bpm: 84.4, year: 1978));
    final other = SuggestionCandidate(
      const YtResult(id: 'z', title: 'Nothing alike', channel: 'Nobody', duration: Duration(seconds: 20)),
      'seed',
      cand('a', 'Band').kind,
    );
    expect(await lookup(other), isNull);
  });

  test('a found suggestion with no BPM is in', () async {
    expect(await suggested(slow, radio(['a']), lookup: (_) async => (bpm: null, year: 1975)), ['a']);
  });

  test('a lookup that hangs costs 5 s: that song is in unchecked, the others are checked', () {
    fakeAsync((time) {
      List<String>? got;
      unawaited(
        suggested(
          slow,
          radio(['a', 'b', 'c']),
          now: () => _now.add(time.elapsed),
          lookup: (c) => c.result.id == 'a'
              ? Completer<({double? bpm, int? year})?>().future
              : Future.value((bpm: c.result.id == 'b' ? 150.0 : 80.0, year: null)),
        ).then((v) => got = v),
      );
      time.elapse(const Duration(seconds: 4));
      expect(got, isNull);
      time.elapse(const Duration(seconds: 2));
      expect(got, unorderedEquals(['a', 'c']));
    });
  });

  test('when every lookup hangs, the 20 s end it', () {
    fakeAsync((time) {
      List<String>? got;
      unawaited(
        suggested(
          slow,
          radio([for (var i = 0; i < 10; i++) 'x$i']),
          now: () => _now.add(time.elapsed),
          lookup: (_) => Completer<({double? bpm, int? year})?>().future,
        ).then((v) => got = v),
      );
      time.elapse(const Duration(seconds: 21));
      // Three timed out one by one; the fourth met the end of the time.
      expect(got, hasLength(3));
    });
  });

  test('the date of a compilation and «0000-00-00» are no year', () async {
    for (final (date, type) in [('1998-01-01', 'compile'), ('0000-00-00', 'album')]) {
      final web = _Web((url, _) {
        if (url.endsWith('/search')) {
          return {
            'data': [
              {'id': 5, 'title': 'Ta', 'duration': 200, 'artist': {'name': 'Band'}},
            ],
          };
        }
        if (url.contains('/album/')) return {'id': 9, 'title': 'x', 'record_type': type, 'release_date': date};
        return {'bpm': 80, 'release_date': date, 'album': {'id': 9}};
      });
      expect(await daylistDeezerLookup(DeezerClient(web, now: () => _now))(cand('a', 'Band')), (bpm: 80.0, year: null));
    }
  });
}
