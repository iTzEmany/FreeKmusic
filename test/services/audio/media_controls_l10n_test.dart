import 'package:audio_service/audio_service.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/media_control_labels.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import '../../support/fake_stream_preparer.dart';
import '../../support/temp_dir.dart';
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

  test('switching the language updates the published controls', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = tempDir();
    final handler = CodecoreAudioHandler(FakeBackend(), PlayQueue(), TrackRepository(db),
        streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {}, online: OnlineEntries(), preparer: FakeStreamPreparer(StreamRowRepository(db), dir));
    addTearDown(handler.dispose);
    var language = 'it';
    handler.controlLabels = () => MediaControlLabels.forLanguage(language);
    handler.republishControls();
    expect(_labels(handler), ['Brano precedente', 'Riproduci', 'Brano successivo']);
    language = 'de';
    handler.republishControls();
    expect(_labels(handler), ['Vorheriger Titel', 'Wiedergabe', 'Nächster Titel']);
  });
}
