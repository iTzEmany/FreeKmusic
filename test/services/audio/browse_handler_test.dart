import 'package:codecore/core/audio/queue_id.dart';
import 'package:audio_service/audio_service.dart' show AudioProcessingState, AudioServiceShuffleMode;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/player_providers.dart' show PlayContextKind;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider, playContextProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/media_browse_tree.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';

void main() {
  late AppDatabase db;
  late CodecoreAudioHandler handler;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final repo = TrackRepository(db);
    final trackWrites = TrackWriteRepository(db);
    await trackWrites.upsertBatch([
      for (var i = 0; i < 3; i++)
        TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'T$i', albumKey: 'alb', format: 'mp3',
            sizeBytes: 1, mtimeMs: 1, addedAt: 1 + i, album: const Value('Alb'),
            trackNumber: Value(i + 1), durationMs: const Value(60000)),
    ]);
    handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), repo, streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  test('without a tree the browser sees nothing and a play request does nothing', () async {
    expect(await handler.getChildren('root'), isEmpty);
    expect(await handler.search('T'), isEmpty);
    await handler.playFromMediaId('track:1@album:alb');
    expect(handler.queueIds, isEmpty);
  });

  test('with the tree: browse, search and play a track of an album as its queue', () async {
    handler.browse = MediaBrowseTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db)));
    expect((await handler.getChildren('root')).map((i) => i.id), contains('albums'));
    final items = await handler.getChildren('album:alb');
    expect(items, hasLength(3));
    expect((await handler.getMediaItem(items[1].id))!.title, 'T1');
    expect((await handler.search('T2')).single.title, 'T2');

    handler.setPlayContext(2, 'Last list of the app');
    await handler.playFromMediaId(items[1].id);
    expect(handler.queueIds, hasLength(3));
    expect(handler.currentIndex, 1);
    expect(handler.currentTrack!.title, 'T1');
    expect(handler.playContext, isNull, reason: 'the car menu is not the app\'s last list');
  });

  test('the context provider sees at once the context an Android Auto id clears', () async {
    handler.browse = MediaBrowseTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db)));
    final c = ProviderContainer(overrides: [audioHandlerProvider.overrideWithValue(handler)]);
    addTearDown(c.dispose);
    handler.setPlayContext(PlayContextKind.playlist.index, 'Mix');
    expect(c.read(playContextProvider)?.name, 'Mix');
    final items = await handler.getChildren('album:alb');
    await handler.playFromMediaId(items[1].id);
    expect(c.read(playContextProvider), isNull);
  });

  test('an id that resolves to nothing leaves the play context alone', () async {
    handler.browse = MediaBrowseTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db)));
    handler.setPlayContext(2, 'Last list of the app');
    await handler.playFromMediaId('radio:nope');
    await handler.playFromMediaId('garbage');
    expect(handler.playContext, (kind: 2, name: 'Last list of the app'));
  });

  test('a failed play request puts an error state on the playback state for the car unit', () async {
    handler.browse = _ThrowingTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db)));
    await handler.playFromMediaId('radio:x');
    final st = handler.playbackState.value;
    expect(st.processingState, AudioProcessingState.error);
    expect(st.errorMessage, contains('radio:x'));
  });

  test('the car error clears on the next shuffle change, and is not shown while something plays', () async {
    handler.browse = _ThrowingTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db)));
    await handler.playFromMediaId('radio:x');
    expect(handler.playbackState.value.processingState, AudioProcessingState.error);
    await handler.setShuffleMode(AudioServiceShuffleMode.all);
    expect(handler.playbackState.value.processingState, isNot(AudioProcessingState.error));

    final ids = (await TrackRepository(db).musicLight()).map((t) => t.id).toList();
    await handler.playQueue([for (final i in ids) QueueId(i)], 0);
    await handler.play();
    expect(handler.playbackState.value.playing, isTrue);
    await handler.playFromMediaId('radio:x');
    expect(handler.playbackState.value.processingState, isNot(AudioProcessingState.error));
  });

  test('choosing a saved station in the browser plays the saved list from it', () async {
    final h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {}, online: OnlineEntries());
    addTearDown(h.dispose);
    final radios = RadioRepository(db);
    for (final id in ['a', 'manual:m', 'c']) {
      await radios.save(RadioStation(id: id, name: 'R $id', streamUrl: 'http://r.test/$id'));
    }
    h.browse = MediaBrowseTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db), radios));
    final items = await h.getChildren('radio');
    expect(items, hasLength(3));

    await h.playFromMediaId(items[1].id);
    expect(h.queueIds, hasLength(3));
    expect(h.currentIndex, 1);
    expect(h.currentTrack!.title, 'R manual:m');
  });

  test('a saved station of the car menu clears the play context and the provider follows', () async {
    final h = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {}, online: OnlineEntries());
    addTearDown(h.dispose);
    final radios = RadioRepository(db);
    await radios.save(const RadioStation(id: 'a', name: 'R a', streamUrl: 'http://r.test/a'));
    h.browse = MediaBrowseTree(DbBrowseSource(
        TrackRepository(db), LibraryQueries(db), PlaylistRepository(db), radios));
    final c = ProviderContainer(overrides: [audioHandlerProvider.overrideWithValue(h)]);
    addTearDown(c.dispose);
    h.setPlayContext(PlayContextKind.playlist.index, 'Mix');
    expect(c.read(playContextProvider)?.name, 'Mix');

    await h.playFromMediaId((await h.getChildren('radio')).single.id);
    expect(h.isRadio, isTrue);
    expect(c.read(playContextProvider), isNull);
  });
}

class _ThrowingTree extends MediaBrowseTree {
  _ThrowingTree(super.source);

  @override
  Future<({List<RadioStation> stations, int index})?> resolveRadio(String mediaId) async => throw StateError('boom');
}
