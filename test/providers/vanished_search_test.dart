import 'dart:async';
import 'dart:io';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/import_row.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart' show coversDirProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/vanished_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

class _Yt implements YoutubeService {
  Object? error;
  @override
  Future<List<YtResult>> search(String query) async => throw error!;
  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async => throw error!;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Handler implements CodecoreAudioHandler {
  @override
  bool replaceQueueId(QueueId oldId, QueueId newId) => true;
  @override
  dynamic noSuchMethod(Invocation i) => i.isGetter ? const Stream<Never>.empty() : null;
}

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => AppSettings();
}

void main() {
  late _Yt yt;
  late ProviderContainer c;

  setUp(() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = tempDir();
    yt = _Yt();
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      folderRepositoryProvider.overrideWithValue(FolderRepository(db)),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      playlistRepositoryProvider.overrideWithValue(PlaylistRepository(db)),
      settingsProvider.overrideWith(_Settings.new),
      audioHandlerProvider.overrideWithValue(_Handler()),
      coversDirProvider.overrideWithValue(dir),
      youtubeServiceProvider.overrideWithValue(yt),
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(File('${dir.path}/d.json'))),
    ]);
    addTearDown(c.dispose);
  });

  const row = ImportRow(index: 0, title: 'Time', artists: ['Pink Floyd']);
  Future<YtResult?> search() => c.read(vanishedTracksProvider).search(row);

  test('only a dead network or a missing yt-dlp is thrown (the pass stops); any other failure is «not found»', () async {
    for (final kind in [YtErrorKind.network, YtErrorKind.toolMissing]) {
      yt.error = YtException(kind);
      await expectLater(search(), throwsA(isA<YtException>()), reason: '$kind');
    }
    for (final e in <Object>[
      const YtException(YtErrorKind.toolOutdated),
      const YtException(YtErrorKind.changed),
      const YtException(YtErrorKind.internal),
      TimeoutException('slow'),
      StateError('broken answer'),
    ]) {
      yt.error = e;
      expect(await search(), isNull, reason: '$e');
    }
  });
}
