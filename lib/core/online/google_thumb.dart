const _googleHosts = {'lh3.googleusercontent.com', 'yt3.googleusercontent.com'};
const _steps = [120, 226, 320, 544];
final _size = RegExp(r'=w\d+-h\d+');

/// Rewrites the size in the address of a Google-hosted picture
/// (`…=w120-h120-p-l90-rj`) to the smallest step (120, 226, 320, 544) that is
/// at least [px] wide, so the image cache reuses a few sizes. Other addresses
/// come back unchanged.
String googleThumbAt(String url, int px) {
  final host = Uri.tryParse(url)?.host;
  if (host == null || !_googleHosts.contains(host)) return url;
  final step = _steps.firstWhere((s) => s >= px, orElse: () => _steps.last);
  return url.replaceFirst(_size, '=w$step-h$step');
}

/// Pictures only from the hosts the app's own sources give (YouTube, YouTube Music, SoundCloud).
bool isPictureHost(Uri u) {
  final h = u.host;
  bool under(String s) => h.length > s.length + 1 && h.endsWith('.$s') && !h.startsWith('.');
  return u.scheme == 'https' && (h == 'i.ytimg.com' || under('googleusercontent.com') || under('ggpht.com') || under('sndcdn.com'));
}

/// The mime of [bytes] when they start as a JPEG or a PNG, null otherwise (a
/// header and nothing else is no picture: the smallest real one is bigger).
String? pictureMime(List<int> bytes) {
  if (bytes.length <= 100) return null;
  if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) return 'image/png';
  return bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF ? 'image/jpeg' : null;
}
