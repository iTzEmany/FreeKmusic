import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/text_utils.dart';
import '../../../core/online/yt_types.dart';
import '../search/query_cleaner.dart';
import 'youtube_urls.dart';

export '../../../core/files/unique_path.dart' show uniquePath;

/// `music.youtube.com` search page filtered on songs.
Uri youtubeMusicSearchUri(String query) => Uri.parse(
    'https://music.youtube.com/search?q=${Uri.encodeQueryComponent(query)}#songs');

/// `music.youtube.com` search page filtered on albums.
Uri youtubeMusicAlbumsUri(String query) => Uri.parse(
    'https://music.youtube.com/search?q=${Uri.encodeQueryComponent(query)}#albums');

const _youtubeHosts = {'youtube.com', 'www.youtube.com', 'm.youtube.com', 'youtu.be'};

bool isYoutubeUrl(String input) {
  final uri = Uri.tryParse(input.trim());
  if (uri == null || !uri.hasScheme) return false;
  // A music.youtube.com watch link is the same video: yt-dlp takes it as it is.
  return _youtubeHosts.contains(uri.host) || classifyYoutubeUrl(input) == YoutubeLinkKind.video;
}

/// `<artist> - <title>` sanitised; used as base name for downloads.
String downloadBaseName(YtResult r) {
  final fixed = r.downloadName;
  if (fixed != null && sanitizeFileName(fixed) != 'track') {
    return sanitizeFileName(fixed);
  }
  final c = cleanSearchQuery(r.title, r.channel);
  final raw = c.artist.isEmpty ? c.title : '${c.artist} - ${c.title}';
  return sanitizeFileName(raw);
}

/// Search + download backend. Desktop runs the `yt-dlp` executable; Android
/// calls yt-dlp embedded in the app through a platform channel.
abstract class YoutubeService {
  Future<List<YtResult>> search(String query);

  /// YouTube Music "Songs" results, with channel, credited artists, album and
  /// duration filled in (one request, no per-video lookups).
  Future<List<YtResult>> searchSongs(String query, {int limit = 5});

  /// Albums matching [query] on YouTube Music: [YtResult.id] is the link of the
  /// album page (there is no other data without opening it).
  Future<List<YtResult>> searchAlbums(String query, {int limit = 3});

  /// The tracks of an album page found by [searchAlbums], in album order, with
  /// artists, album name and length filled in.
  Future<List<YtResult>> albumTracks(String albumLink);

  /// The videos of a YouTube playlist or channel ([url] is a playlist page or
  /// a channel's Videos tab, see `listingUrl`), at most [limit], in the order
  /// YouTube gives them. Empty by default: only the real services list.
  Future<PlaylistListing> listPlaylist(String url, {int limit = 500}) async =>
      const PlaylistListing.empty();

  /// Emits progress; the last event carries the final file path. A cancelled
  /// download ends without a path and leaves no partial files.
  Stream<DownloadProgress> download(YtResult r, Directory outDir,
      {CancelToken? cancel, DownloadOptions options = const DownloadOptions()});

  /// Version string of the yt-dlp in use (`2026.08.19`); null when unknown or
  /// when the tool is missing.
  Future<String?> toolVersion();

  void close() {}
}
