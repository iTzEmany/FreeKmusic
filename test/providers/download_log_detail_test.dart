import 'dart:convert';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/providers/download_log_detail.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:flutter_test/flutter_test.dart';

const _result = YtResult(
  id: 'abc',
  title: 'T',
  channel: 'C',
  duration: Duration(seconds: 61),
  artists: ['A', 'B'],
  album: 'Al',
  thumbnailUrl: 'https://i.example/t.jpg',
  webpageUrl: 'https://soundcloud.com/a/t',
  downloadName: 'A - T',
  subdir: 'Mix',
  source: MediaSource.soundcloud,
);

Map<String, Object?> _round(Map<String, Object?> d) => jsonDecode(jsonEncode(d)) as Map<String, Object?>;

void main() {
  test('every cause is kept and the request reads back the same', () {
    for (final kind in YtErrorKind.values) {
      final d = _round(downloadDetail(DownloadItem(id: 1, result: _result, error: kind, tag: 'addto:3,4')));
      expect((d['reason'], d['tag']), (kind.name, 'addto:3,4'));
      final r = ytResultFromDetail(d)!;
      expect(
        (r.id, r.title, r.channel, r.duration, r.source, r.webpageUrl, r.downloadName, r.subdir, r.album),
        ('abc', 'T', 'C', _result.duration, _result.source, _result.webpageUrl, 'A - T', 'Mix', 'Al'),
      );
      expect(r.artists, _result.artists);
      expect(r.thumbnailUrl, _result.thumbnailUrl);
    }
  });

  test('nothing secret is kept: a signed address loses its query, another tag is not stored', () {
    final d = downloadDetail(const DownloadItem(
      id: 1,
      result: YtResult(id: 'a', title: 't', channel: 'c', duration: null, webpageUrl: 'https://x.example/p?secret_token=S3'),
      tag: 'import:1:2',
    ));
    expect(jsonEncode(d), isNot(contains('S3')));
    expect(d.keys, ['yt']);
  });

  test('userinfo, fragment and any query but «v» never stored', () {
    String? kept(String url) => (downloadDetail(DownloadItem(
        id: 1,
        result: YtResult(id: 'a', title: 't', channel: 'c', duration: null, webpageUrl: url))
    )['yt']! as Map)['webpageUrl'] as String?;
    for (final q in ['#access_token=S', '?auth=S', '?apikey=S', '?jwt=S&session=S', '?Policy=S', '?hdnts=exp~S', '?sig=S&x=%FF']) {
      expect(kept('https://user:S@host.example/a$q'), 'https://host.example/a', reason: q);
    }
    expect(kept('https://www.youtube.com/watch?v=abc&si=S'), 'https://www.youtube.com/watch?v=abc');
    expect(kept('not an address'), isNull);
  });

  test('a request that cannot be trusted is null', () {
    expect(ytResultFromDetail(null), isNull);
    expect(ytResultFromDetail(const {'reason': 'network'}), isNull);
    expect(ytResultFromDetail(const {'yt': {'id': 'a', 'title': 't', 'channel': 'c', 'source': 'other'}}), isNull);
    expect(ytResultFromDetail(const {'yt': {'title': 't', 'channel': 'c', 'source': 'youtube'}}), isNull);
  });

  test('an episode keeps its id and which failure it was', () {
    expect(
      episodeDetail(const EpisodeDownload(episodeId: 7, title: 'e', error: PodcastErrorKind.offline)),
      {'kindOf': 'podcast', 'episodeId': 7, 'reason': 'offline'},
    );
    expect(
      episodeDetail(const EpisodeDownload(
          episodeId: 7, title: 'e', error: PodcastErrorKind.network, ytError: YtErrorKind.toolMissing)),
      {'kindOf': 'podcast', 'episodeId': 7, 'reason': 'toolMissing', 'fromYt': true},
    );
  });
}
