import 'package:audio_service/audio_service.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/media_browse_tree.dart';
import 'package:codecore/services/audio/media_control_labels.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/audio/remote_transport.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

List<String> _labels(CodecoreAudioHandler h) =>
    [for (final c in h.playbackState.value.controls) c.label];

void main() {
  test('labels come from the ARB of the language', () {
    final it = MediaControlLabels.forLanguage('it');
    expect([it.previous.label, it.play.label, it.pause.label, it.next.label],
        ['Brano precedente', 'Riproduci', 'Pausa', 'Brano successivo']);
    final de = MediaControlLabels.forLanguage('de');
    expect([de.previous.label, de.play.label, de.pause.label, de.next.label],
        ['Vorheriger Titel', 'Wiedergabe', 'Pause', 'Nächster Titel']);
    // Same buttons, only the labels change.
    expect(it.play.action, MediaControl.play.action);
    expect(it.play.androidIcon, MediaControl.play.androidIcon);
  });

  test('an unsupported language falls back to Italian', () {
    expect(MediaControlLabels.forLanguage('zh').play.label, 'Riproduci');
    expect(MediaControlLabels.forLanguage(''), same(MediaControlLabels.forLanguage('it')));
  });

  test('a publish before the container exists uses the stored language and does not throw', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    addTearDown(handler.dispose);
    final language = LiveLanguage(() => 'de'); // never bound: no container yet
    handler.controlLabels = () => MediaControlLabels.forLanguage(language());
    handler.attachRemote(_Remote());
    expect(_labels(handler), ['Wiedergabe', 'Nächster Titel']);
    expect(language(), 'de');
    language.bind(() => 'it');
    expect(language(), 'it');
  });

  group('with the real settings provider', () {
    late AppDatabase db;
    late CodecoreAudioHandler handler;
    late ProviderContainer container;
    late int id;
    late LiveLanguage language;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
      id = (await db.select(db.tracks).get()).single.id;
      handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db),
          streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      container = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      ]);
      // The same wiring as main.dart.
      language = LiveLanguage(() => 'it')..bind(() => container.read(settingsProvider).language);
      handler.controlLabels = () => MediaControlLabels.forLanguage(language());
      container.listen(settingsProvider.select((s) => s.language), (_, _) => handler.republishControls());
    });
    tearDown(() async {
      await container.read(settingsProvider.notifier).flush();
      container.dispose();
      await handler.dispose();
      await db.close();
    });

    test('a language just chosen shows at once, before it is saved', () async {
      await handler.playQueue([QueueId(id)], 0);
      container.read(settingsProvider.notifier).update((s) => s.copyWith(language: 'it'));
      expect(_labels(handler), ['Brano precedente', 'Pausa', 'Brano successivo']); // playQueue starts playing
      container.read(settingsProvider.notifier).update((s) => s.copyWith(language: 'de'));
      expect(_labels(handler), ['Vorheriger Titel', 'Pause', 'Nächster Titel']);
    });

    test('languageChanged relabels the buttons, the loading subtitle source and the browse folders', () async {
      handler.browse = MediaBrowseTree(_NoSource());
      await handler.playQueue([QueueId(id)], 0);
      handler.languageChanged('de');
      expect(handler.browse!.labels.favorites, 'Favoriten');
      container.read(settingsProvider.notifier).update((s) => s.copyWith(language: 'de'));
      handler.languageChanged('de');
      expect(_labels(handler), ['Vorheriger Titel', 'Pause', 'Nächster Titel']);
    });

    test('also while a Jam owns the controls', () async {
      handler.attachRemote(_Remote());
      container.read(settingsProvider.notifier).update((s) => s.copyWith(language: 'it'));
      expect(_labels(handler), ['Riproduci', 'Brano successivo']);
      container.read(settingsProvider.notifier).update((s) => s.copyWith(language: 'de'));
      expect(_labels(handler), ['Wiedergabe', 'Nächster Titel']);
      expect(handler.playbackState.value.androidCompactActionIndices, [0, 1]);
    });
  });
}

class _NoSource implements BrowseSource {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Remote implements RemoteTransport {
  @override
  RemoteStatus get status => const RemoteStatus(title: 'x', playing: false, canSkip: true);
  @override
  Stream<RemoteStatus> get changes => const Stream.empty();
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> next() async {}
  @override
  Future<void> previous() async {}
  @override
  Future<void> seek(Duration position) async {}
}
