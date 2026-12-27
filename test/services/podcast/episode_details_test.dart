import 'dart:io';

import 'package:codecore/core/pending_writes.dart';
import 'package:codecore/core/podcast/episode_details.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/podcast/episode_info_store.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/services/podcast/episode_details_loader.dart';
import 'package:codecore/services/podcast/episode_extras.dart';
import 'package:codecore/services/podcast/rss_parser.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

// A real Podlove / Podcasting 2.0 item, cut down.
String _feed(String items) => '''<?xml version="1.0"?>
<rss version="2.0" xmlns:psc="http://podlove.org/simple-chapters"
  xmlns:podcast="https://podcastindex.org/namespace/1.0"
  xmlns:content="http://purl.org/rss/1.0/modules/content/"><channel><title>Voci</title>$items</channel></rss>''';

String _item(String guid, [String extra = '']) =>
    '<item><guid>$guid</guid><title>$guid</title><itunes:duration>10:00</itunes:duration>'
    '<enclosure url="https://cdn.test/$guid.mp3" type="audio/mpeg"/>$extra</item>';

const _psc = '<psc:chapters version="1.2">'
    '<psc:chapter start="00:05:00.500" title="Il porto &amp; la notte" />'
    '<psc:chapter start="0" title="Intro" />'
    '<psc:chapter start="5:00.500" title="doppione" />'
    '<psc:chapter start="2:00" />'
    '<psc:chapter start="1:00:00" title="oltre la durata" />'
    '<psc:chapter start="Infinity" title="rotto" /><psc:chapter title="senza inizio" />'
    '</psc:chapters>';

const _links = '<description><![CDATA[<p>Foto nella <a href="https://voci.test/ep?a=1&amp;b=2">pagina dell’episodio</a>.</p>'
    '<p>12:30 fine, 01:15 il faro. <a href="mailto:ciao@voci.test">Scrivici</a> <a href="javascript:alert(1)">qui</a>'
    '<a href="https://t.test/p"><img src="https://t.test/pixel.gif"/></a></p>]]></description>';

void main() {
  late AppDatabase db;
  late EpisodeInfoStore store;
  late PodcastRepository repo;
  late Directory dir;

  setUp(() {
    dir = tempDir();
    db = AppDatabase(NativeDatabase.memory());
    store = EpisodeInfoStore(() async => dir.path);
    repo = PodcastRepository(db, info: store);
  });
  tearDown(() => db.close());

  Future<int> subscribe(String items) async =>
      repo.subscribe('https://voci.test/feed', parseFeedSync(_feed(items)), now: 1);

  Future<EpisodeDetails> open(int podcast, String guid, {Future<String> Function(String, CancelToken)? fetch}) async {
    final e = (await repo.episodeByGuid(podcast, guid))!;
    return loadEpisodeDetails(
      store: store,
      fetch: fetch ?? (_, _) => fail('no request expected'),
      podcastId: podcast,
      guid: guid,
      duration: Duration(milliseconds: e.durationMs!),
      cancel: CancelToken(),
    );
  }

  test('psc chapters: sorted, one per time, none past the end, untitled kept', () async {
    final id = await subscribe(_item('a', _psc));
    final d = await open(id, 'a');
    expect(d.chapters, const [
      EpisodeChapter(Duration.zero, 'Intro'),
      EpisodeChapter(Duration(minutes: 2)),
      EpisodeChapter(Duration(minutes: 5, milliseconds: 500), 'Il porto & la notte'),
    ]);
    expect(chapterIndexAt(d.chapters, const Duration(minutes: 3)), 1);
  });

  test('an episode already saved gets its chapters at the next refresh', () async {
    final id = await subscribe(_item('a'));
    expect((await open(id, 'a')).chapters, isEmpty);
    await repo.upsertEpisodes(id, parseFeedSync(_feed(_item('a', _psc))).episodes);
    expect((await open(id, 'a')).chapters, hasLength(3));
  });

  test('links and times of the description: text only, no script address, no pixel', () async {
    final id = await subscribe(_item('a', _links));
    final d = await open(id, 'a');
    expect(d.links, const [
      EpisodeLink('pagina dell’episodio', 'https://voci.test/ep?a=1&b=2'),
    ]);
    final text = (await repo.episodeByGuid(id, 'a'))!.description!;
    expect(text, isNot(contains('<')));
    final parts = episodeTextParts(text, d.links, duration: const Duration(minutes: 10));
    expect(parts.map((p) => p.text).join(), text);
    expect([for (final p in parts) if (p.url != null) p.url], [for (final l in d.links) l.url]);
    // 12:30 is past the end: plain text.
    expect([for (final p in parts) if (p.time != null) p.time], [const Duration(minutes: 1, seconds: 15)]);
    final bare = episodeTextParts('Vedi https://voci.test/x. Alle 1:02:03!', const []);
    expect(bare.toString(), contains('[https://voci.test/x](https://voci.test/x)'));
    expect(bare.where((p) => p.time != null).single.time, const Duration(hours: 1, minutes: 2, seconds: 3));
  });

  test('a chapters file is asked once, then read from disk', () async {
    final id = await subscribe(_item('a',
        '<podcast:chapters url="https://voci.test/c.json?token=x" type="application/json+chapters"/>'));
    var asked = 0;
    Future<String> fetch(String url, CancelToken _) async {
      asked++;
      return '{"version":"1.2.0","chapters":[{"startTime":90.5,"title":"Due"},{"startTime":0},'
          '{"startTime":30,"toc":false},{"startTime":"x"},{"startTime":9999,"title":"oltre"},7]}';
    }

    const want = [EpisodeChapter(Duration.zero), EpisodeChapter(Duration(milliseconds: 90500), 'Due')];
    expect((await open(id, 'a', fetch: fetch)).chapters, want);
    expect((await open(id, 'a', fetch: fetch)).chapters, want);
    expect(asked, 1);
  });

  test('a broken or unreachable chapters file gives none and is tried again', () async {
    final id = await subscribe(_item('a', '<podcast:chapters url="https://voci.test/c.json" type="application/json"/>'));
    expect((await open(id, 'a', fetch: (_, _) async => '{"chapters":')).chapters, isEmpty);
    expect((await open(id, 'a', fetch: (_, _) async => throw const SocketException('x'))).chapters, isEmpty);
    expect((await open(id, 'a', fetch: (_, _) async => '{"chapters":[{"startTime":1}]}')).chapters, hasLength(1));
  });

  test('a hostile chapter block never fails the feed', () {
    final feed = parseFeedSync(_feed(_item(
        'a',
        '<itunes:duration>NaN</itunes:duration><psc:chapters><psc:chapter start="NaN:1"/></psc:chapters>'
            '<podcast:chapters url="file:///etc/passwd" type="application/json+chapters"/>')));
    expect(feed.episodes.single.chapters, isEmpty);
    expect(feed.episodes.single.chaptersUrl, isNull);
    expect(parseItunesDuration('Infinity'), isNull);
    expect(() => parseJsonChapters('[]'), throwsFormatException);
    expect(descriptionLinks(['<a href="https://x.test">' * 20000]), isEmpty);
  });

  test('unsubscribing deletes the files', () async {
    final id = await subscribe(_item('a', _psc));
    await store.writeChapters(id, 'a', 'https://voci.test/c.json', const [EpisodeChapter(Duration.zero)]);
    await repo.unsubscribe(id);
    await PendingWrites.drain();
    expect(dir.listSync(), isEmpty);
  });

  test('a huge run of «<» in a title or description does not freeze the parser', () {
    final hostile = '<' * 200000;
    final watch = Stopwatch()..start();
    parseJsonChapters('{"chapters":[{"startTime":1,"title":"$hostile"}]}');
    plainText(hostile);
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)), reason: 'linear, not quadratic');
  });

  test('a description full of times is cut into a bounded number of marks', () {
    final text = '1:00 ' * 5000;
    final parts = episodeTextParts(text, const []);
    expect(parts.where((p) => p.time != null).length, kMaxTextMarks);
    expect(parts.map((p) => p.text).join(), text);
  });

  const file = '<podcast:chapters url="https://voci.test/c.json" type="application/json+chapters"/>';
  Future<String> one(String _, CancelToken _) async => '{"chapters":[{"startTime":1,"title":"file"}]}';

  test('the feed’s own chapters win: the file is not asked', () async {
    final id = await subscribe(_item('a', '$_psc$file'));
    expect((await open(id, 'a')).chapters.first.title, 'Intro');
  });

  test('a new chapters address is asked again, a refresh alone is not', () async {
    var asked = 0;
    Future<String> fetch(String url, CancelToken c) {
      asked++;
      return one(url, c);
    }

    final id = await subscribe(_item('a', file));
    await open(id, 'a', fetch: fetch);
    await subscribe(_item('a', file));
    await open(id, 'a', fetch: fetch);
    expect(asked, 1, reason: 'the refresh keeps the copy');
    await subscribe(_item('a', file.replaceFirst('c.json', 'd.json')));
    await open(id, 'a', fetch: fetch);
    expect(asked, 2);
  });

  test('link words are whole words', () {
    final parts = episodeTextParts('Un acquisto, poi qui', const [EpisodeLink('qui', 'https://x.test')]);
    expect(parts.first.text, 'Un acquisto, poi ');
    expect(parts.last.url, 'https://x.test');
  });

  test('chapters: at most 200, a titled one wins its time, none at the very end', () {
    final many = [for (var i = 0; i < 300; i++) EpisodeChapter(Duration(seconds: i), 't')];
    expect(normalizeChapters(many), hasLength(kMaxChapters));
    const at = Duration(seconds: 5);
    expect(normalizeChapters(const [EpisodeChapter(at), EpisodeChapter(at, 'con titolo')]).single.title, 'con titolo');
    expect(normalizeChapters(const [EpisodeChapter(at)], duration: at), isEmpty);
  });

  test('a balanced ) stays in the address', () {
    String url(String text) => episodeTextParts(text, const []).singleWhere((p) => p.url != null).url!;
    const wiki = 'https://en.wikipedia.org/wiki/Heat_(1995_film)';
    expect(url('Vedi $wiki oggi'), wiki);
    expect(url('(vedi $wiki).'), wiki);
    expect(url('(vedi https://x.test/a).'), 'https://x.test/a');
  });

  test('nothing is written for a removed podcast, and leftovers go', () async {
    // Left by a removal in an earlier run.
    await File('${dir.path}/999.json').writeAsString('{}');
    await Directory('${dir.path}/999').create();
    final id = await subscribe(_item('a', _psc));
    await repo.unsubscribe(id);
    // A refresh and a chapters download that end after the removal.
    store.feedRead(id, parseFeedSync(_feed(_item('a', _psc))).episodes, const {'a'});
    await store.writeChapters(id, 'a', 'https://voci.test/c.json', const [EpisodeChapter(Duration.zero)]);
    await PendingWrites.drain();
    expect(dir.listSync(), isEmpty);
  });
}
