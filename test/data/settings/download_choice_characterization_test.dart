// F-1627 (fase 256): quality and format are one choice in the settings; yt-dlp still gets the stored pair,
// so this table stays the oracle of what a stored pair downloads, and what a pick downloads.
import 'package:codecore/core/online/download_choice.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/ytdlp/yt_dlp_args.dart';
import 'package:flutter_test/flutter_test.dart';

const _preferM4a = 'bestaudio[ext=m4a]/bestaudio/best';
const _cap135 = 'bestaudio[abr<=135]/bestaudio';
const _cap64 = 'bestaudio[abr<=64]/worstaudio';

/// (format, quality, selector, --audio-format, --audio-quality, reserved extension) with ffmpeg.
const _withFfmpeg = <(DownloadFormat, AudioQuality, String, String?, String?, String)>[
  (DownloadFormat.original, AudioQuality.high, 'bestaudio/best', null, null, 'opus'),
  (DownloadFormat.original, AudioQuality.medium, _cap135, null, null, 'opus'),
  (DownloadFormat.original, AudioQuality.low, _cap64, null, null, 'opus'),
  (DownloadFormat.m4a, AudioQuality.high, _preferM4a, 'm4a', '192K', 'm4a'),
  (DownloadFormat.m4a, AudioQuality.medium, _cap135, 'm4a', '135K', 'm4a'),
  (DownloadFormat.m4a, AudioQuality.low, _cap64, 'm4a', '64K', 'm4a'),
  (DownloadFormat.mp3High, AudioQuality.high, 'bestaudio/best', 'mp3', '320K', 'mp3'),
  (DownloadFormat.mp3High, AudioQuality.medium, _cap135, 'mp3', '135K', 'mp3'),
  (DownloadFormat.mp3High, AudioQuality.low, _cap64, 'mp3', '64K', 'mp3'),
  // MP3 192 + Alta: the 192K of the format itself.
  (DownloadFormat.mp3Low, AudioQuality.high, 'bestaudio/best', 'mp3', '192K', 'mp3'),
  (DownloadFormat.mp3Low, AudioQuality.medium, _cap135, 'mp3', '135K', 'mp3'),
  (DownloadFormat.mp3Low, AudioQuality.low, _cap64, 'mp3', '64K', 'mp3'),
];

List<String> _args(DownloadFormat f, AudioQuality q, bool ffmpeg) => buildDownloadArgs(
      url: 'https://www.youtube.com/watch?v=abc',
      stem: '/d/Song',
      hasFfmpeg: ffmpeg,
      options: DownloadOptions(format: f, quality: q),
    );

/// The part of the command that depends on the choice: from -f up to -o.
List<String> _choicePart(List<String> a) => a.sublist(a.indexOf('-f'), a.indexOf('-o'));

void main() {
  test('with ffmpeg: every quality x format gives these yt-dlp arguments and this extension', () {
    expect(_withFfmpeg, hasLength(DownloadFormat.values.length * AudioQuality.values.length));
    for (final (f, q, sel, af, aq, ext) in _withFfmpeg) {
      final why = '$f + $q';
      expect(_choicePart(_args(f, q, true)),
          ['-f', sel, '-x', if (af != null) ...['--audio-format', af, '--audio-quality', aq!]],
          reason: why);
      final o = DownloadOptions(format: f, quality: q);
      expect(reservedExtension(hasFfmpeg: true, options: o), ext, reason: why);
      final c = downloadChoice(f, hasFfmpeg: true, quality: q);
      expect((c.selector, c.audioFormat, c.quality), (sel, af, aq), reason: why);
    }
  });

  test('without ffmpeg: nothing is converted, m4a is preferred, the extension is m4a (medium and low only cap the source)', () {
    for (final f in DownloadFormat.values) {
      for (final (q, sel) in [
        (AudioQuality.high, _preferM4a),
        (AudioQuality.medium, _cap135),
        (AudioQuality.low, _cap64),
      ]) {
        final why = '$f + $q';
        expect(_choicePart(_args(f, q, false)), ['-f', sel], reason: why);
        expect(reservedExtension(hasFfmpeg: false, options: DownloadOptions(format: f, quality: q)), 'm4a', reason: why);
      }
    }
  });

  test('a podcast selector is never converted, whatever format and quality', () {
    for (final f in DownloadFormat.values) {
      for (final q in AudioQuality.values) {
        final o = DownloadOptions(format: f, quality: q, selector: podcastAudioSelector);
        expect(_choicePart(buildDownloadArgs(url: 'https://x.test/e', stem: '/d/E', hasFfmpeg: true, options: o)),
            ['-f', podcastAudioSelector, '-x'],
            reason: '$f + $q');
        expect(reservedExtension(hasFfmpeg: true, options: o), 'opus');
        expect(_choicePart(buildDownloadArgs(url: 'https://x.test/e', stem: '/d/E', hasFfmpeg: false, options: o)),
            ['-f', podcastAudioSelector],
            reason: '$f + $q without ffmpeg');
        expect(reservedExtension(hasFfmpeg: false, options: o), 'm4a');
      }
    }
  });

  // Flipped: what the user can pick is no more the 12 pairs but five of them.
  test('the five picks download what their pair downloaded before', () {
    for (final c in DownloadChoice.values) {
      final row = _withFfmpeg.singleWhere((r) => r.$1 == c.format && r.$2 == c.quality);
      final o = DownloadOptions(format: c.format, quality: c.quality);
      expect(
        _choicePart(_args(c.format, c.quality, true)),
        ['-f', row.$3, '-x', if (row.$4 != null) ...['--audio-format', row.$4!, '--audio-quality', row.$5!]],
        reason: c.name,
      );
      expect(reservedExtension(hasFfmpeg: true, options: o), row.$6, reason: c.name);
    }
  });

  test('the default options are m4a at high quality', () {
    const o = DownloadOptions();
    expect((o.format, o.quality), (DownloadFormat.m4a, AudioQuality.high));
  });
}
