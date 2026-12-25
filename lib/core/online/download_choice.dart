import 'yt_types.dart';

/// The one «Qualità dei download» setting (F-1627): a way to read and write the stored pair
/// `downloadFormat` + `downloadQuality`, which stay as they are.
enum DownloadChoice {
  original(DownloadFormat.original, AudioQuality.high),
  m4a(DownloadFormat.m4a, AudioQuality.high),
  mp3High(DownloadFormat.mp3High, AudioQuality.high),
  mp3Light(DownloadFormat.mp3Low, AudioQuality.high),
  saveSpace(DownloadFormat.original, AudioQuality.low);

  const DownloadChoice(this.format, this.quality);

  /// The pair a pick writes.
  final DownloadFormat format;
  final AudioQuality quality;

  /// The choice shown for a stored pair: its own, or the closest one (the format is kept, the
  /// bitrate cap is not).
  static DownloadChoice of(DownloadFormat format, AudioQuality quality) => switch (format) {
    DownloadFormat.original => quality == AudioQuality.low ? saveSpace : original,
    DownloadFormat.m4a => m4a,
    DownloadFormat.mp3High => quality == AudioQuality.high ? mp3High : mp3Light,
    DownloadFormat.mp3Low => mp3Light,
  };
}
