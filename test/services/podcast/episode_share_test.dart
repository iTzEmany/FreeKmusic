import 'package:codecore/services/podcast/episode_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String share({String? link, int source = 0, String? key}) => episodeShareText(
    title: 'Ep 1',
    podcast: 'Show',
    link: link,
    audioUrl: 'https://cdn.x/a.mp3',
    source: source,
    key: key,
  );

  test('title, podcast and the page of the episode', () {
    expect(share(link: 'https://x.org/ep1'), 'Ep 1 · Show\nhttps://x.org/ep1');
  });

  test('no link, or one that is not http(s): the audio address (R111)', () {
    for (final l in [null, '', '  ', 'javascript:alert(1)', 'file:///etc/passwd', '/relative']) {
      expect(share(link: l), 'Ep 1 · Show\nhttps://cdn.x/a.mp3', reason: '$l');
    }
  });

  test('a YouTube Music episode shares its music.youtube.com page, from the key', () {
    for (final k in ['youtube:abcdefghijk', 'abcdefghijk']) {
      expect(share(source: 1, key: k, link: 'https://x.org/ep1'), 'Ep 1 · Show\nhttps://music.youtube.com/watch?v=abcdefghijk');
    }
  });

  test('a YouTube Music episode with a missing or odd key falls back to link, then audio', () {
    expect(share(source: 1, key: 'bad key', link: 'https://x.org/ep1'), 'Ep 1 · Show\nhttps://x.org/ep1');
    expect(share(source: 1), 'Ep 1 · Show\nhttps://cdn.x/a.mp3');
  });

  test('the link is trimmed; youtube: is stripped only at the start; an empty key falls back', () {
    expect(share(link: ' https://a.b/x '), 'Ep 1 · Show\nhttps://a.b/x');
    expect(share(source: 1, key: 'AAAyoutube:BBBBBBBB'), 'Ep 1 · Show\nhttps://cdn.x/a.mp3');
    expect(share(source: 1, key: ''), 'Ep 1 · Show\nhttps://cdn.x/a.mp3');
  });
}
