// Flipped by F-1526 (fase 244)
import 'package:codecore/services/online/search/shared_text.dart';
import 'package:codecore/services/online/ytdlp/youtube_urls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classifyYoutubeUrl today: music.youtube.com/watch is other', () {
    const table = <String, YoutubeLinkKind>{
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ': YoutubeLinkKind.video,
      'https://youtu.be/dQw4w9WgXcQ': YoutubeLinkKind.video,
      'https://music.youtube.com/watch?v=dQw4w9WgXcQ': YoutubeLinkKind.other, // F-1526 makes it video
      'https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=OLAK5uy_abc': YoutubeLinkKind.playlist,
      'https://www.youtube.com/playlist?list=PLabc123': YoutubeLinkKind.playlist,
      'https://music.youtube.com/browse/MPREb_abc123': YoutubeLinkKind.album,
      'https://music.youtube.com/browse/UCabc123': YoutubeLinkKind.other,
      'https://www.youtube.com/@Computerphile': YoutubeLinkKind.channel,
      'https://evil.example.com/watch?v=dQw4w9WgXcQ': YoutubeLinkKind.other,
      'https://www.youtube.com.evil.example/watch?v=dQw4w9WgXcQ': YoutubeLinkKind.other,
    };
    expect({for (final u in table.keys) u: classifyYoutubeUrl(u)}, table);
  });

  test('routeSharedText with only a link: known links are SharedLink, music watch is a plain search', () {
    SharedText route(String s) => routeSharedText(s);
    expect(route('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), isA<SharedLink>().having((l) => l.url, 'url', 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'));
    expect(route('https://youtu.be/dQw4w9WgXcQ'), isA<SharedLink>());
    expect(route('https://music.youtube.com/playlist?list=OLAK5uy_abc'), isA<SharedLink>());
    expect(route('https://music.youtube.com/browse/MPREb_abc123'), isA<SharedLink>());
    const music = 'https://music.youtube.com/watch?v=dQw4w9WgXcQ';
    expect(route(music), isA<PlainShare>().having((p) => p.text, 'text', music)); // F-1526 makes it a SharedLink
    const evil = 'https://evil.example.com/watch?v=dQw4w9WgXcQ';
    expect(route(evil), isA<PlainShare>().having((p) => p.text, 'text', evil));
  });
}
