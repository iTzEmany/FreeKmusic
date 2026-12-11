import 'package:codecore/core/text/song_key.dart';
import 'package:flutter_test/flutter_test.dart';

// Characterization: (title, songKey(t), songKey(t, edition: true)) recorded
// from the former matchTitleKey / libraryTitleKey.
const _golden = <(String, String, String)>[
  ('Let It Be (Remastered 2009)', 'let it be', 'let it be'),
  ('Singalong Junk - Remastered 2011', 'singalong junk', 'singalong junk'),
  ('Going to California - Remaster', 'going to california', 'going to california'),
  ('Out On A Limb (feat. Teena Marie)', 'out on a limb', 'out on a limb'),
  ('Song [ft. Someone]', 'song', 'song'),
  ('Song - feat. Someone Else', 'song', 'song'),
  ('Song (with Other)', 'song', 'song'),
  ('Felicità', 'felicita', 'felicita'),
  ('Café del Mar', 'cafe del mar', 'cafe del mar'),
  ('Blowin\' in the Wind', 'blowin in the wind', 'blowin in the wind'),
  ('Song - Radio Edit', 'song', 'song'),
  ('Song (Radio Edit)', 'song', 'song'),
  ('Song (Single Version)', 'song', 'song'),
  ('Song - Mono', 'song', 'song'),
  ('Song (Stereo)', 'song', 'song'),
  ('Song (Explicit)', 'song', 'song'),
  ('Stairway to Heaven - (Live at MSG 1973) [Remaster]', 'stairway to heaven live at msg 1973', 'stairway to heaven live at msg 1973'),
  ('Idea 22 (Slowed + Reverb)', 'idea 22 slowed reverb', 'idea 22 slowed reverb'),
  ('Hello (Live)', 'hello live', 'hello live'),
  ('Hello (Remix)', 'hello remix', 'hello remix'),
  ('Album (Deluxe Edition)', 'album deluxe edition', 'album'),
  ('Album - Deluxe Edition', 'album deluxe edition', 'album'),
  ('Album (40th Anniversary Edition)', 'album 40th anniversary edition', 'album'),
  ('Album [Expanded Edition]', 'album expanded edition', 'album'),
  ('Album (Special Bonus Edition)', 'album special bonus edition', 'album'),
  ('Song (Album Version)', 'song', 'song'),
  ('Song - Album Version', 'song', 'song'),
  ('Song (Spanish Edition)', 'song spanish edition', 'song spanish edition'),
  ('Song (Taylor\'s Version)', 'song taylor s version', 'song taylor s version'),
  ('Song (Piano Version)', 'song piano version', 'song piano version'),
  ('Song - 2011 Remaster', 'song', 'song'),
  ('Song (The Deluxe)', 'song the deluxe', 'song'),
  ('夜に駆ける', '夜に駆ける', '夜に駆ける'),
  ('YOASOBI - 夜に駆ける (Remastered)', 'yoasobi 夜に駆ける', 'yoasobi 夜に駆ける'),
  ('Ünïcödé Tïtle', 'unicode title', 'unicode title'),
  ('!!!', '', '!!!'),
  ('+', '', '+'),
  ('(Deluxe Edition)', 'deluxe edition', '(deluxe edition)'),
  (' - Remaster', '', '- remaster'),
  ('()', '', '()'),
  ('', '', ''),
  ('', '', ''),
  ('   spaced   out   ', 'spaced out', 'spaced out'),
  ('UPPER lower MiXeD', 'upper lower mixed', 'upper lower mixed'),
  ('Song (Unclosed', 'song unclosed', 'song unclosed'),
  ('Song (Deluxe Edition) (feat. X)', 'song deluxe edition', 'song'),
  ('Song - Deluxe - Live', 'song deluxe live', 'song deluxe live'),
  ('AC/DC - T.N.T.', 'ac dc t n t', 'ac dc t n t'),
  ('Rock & Roll (Remastered) [Live]', 'rock and roll live', 'rock and roll live'),
  ('99 Problems (Explicit) - Radio Edit', '99 problems', '99 problems'),
];

void main() {
  test('songKey reproduces matchTitleKey and libraryTitleKey', () {
    for (final (t, plain, edition) in _golden) {
      expect(songKey(t), plain, reason: t);
      expect(songKey(t, edition: true), edition, reason: t);
    }
  });

  test('huge unclosed titles: edition mode caps at 500 chars', () {
    final a = '${'A' * 600} (Deluxe Edition';
    expect(songKey(a).length, 615);
    expect(songKey(a, edition: true).length, 500);
    final x = '${'x ' * 400}(unclosed';
    expect(songKey(x).length, 808);
    expect(songKey(x, edition: true).length, 499);
  });

  group('mixDiffers', () {
    test('a different version marker in brackets or after a dash differs', () {
      expect(mixDiffers('Imagine - Remastered 2010', 'Imagine (Ultimate Mix)'), isTrue);
      expect(mixDiffers('Song', 'Song [Acoustic]'), isTrue);
      expect(mixDiffers('Song', 'Song - Live'), isTrue);
    });
    test('radio edit, a remaster, a title word and mix vs remix do not', () {
      expect(mixDiffers('Song (Radio Edit)', 'Song'), isFalse);
      expect(mixDiffers('Cover Me', 'Cover Me (Remastered 2011)'), isFalse);
      expect(mixDiffers('Cover Me', 'Cover Me'), isFalse);
      expect(mixDiffers('Song (Mix)', 'Song (Remix)'), isFalse);
      expect(mixDiffers('Song (Live)', 'Song (Live at X)'), isFalse);
    });
  });
}

