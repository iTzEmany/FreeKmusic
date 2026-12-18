import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/ui/widgets/track_details_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Track _row({int kind = 0, String path = '/m/a.flac', bool saved = false, String format = 'flac', int size = 3145728}) => Track(
  hiddenByFolder: false, excludeFromStats: false,
  saved: saved,
  coverSource: 0,
  id: 7,
  path: path,
  title: 'Song',
  artist: 'Band',
  album: 'Alb',
  albumKey: 'band|alb',
  durationMs: 90000,
  format: format,
  sizeBytes: size,
  mtimeMs: 0,
  hasCover: false,
  coverKey: null,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: kind,
  addedAt: DateTime(2026, 3, 4).millisecondsSinceEpoch,
  playCount: 5,
);

Future<Harness> _open(WidgetTester tester, Track t) async {
  final h = await Harness.create(tester);
  await h.pump(tester, Scaffold(body: TrackDetailsSheet(track: t)));
  return h;
}

void main() {
  testWidgets('a file on the device shows path, format, size, duration, date and plays', (tester) async {
    final h = await _open(tester, _row());
    for (final t in ['Percorso', 'Formato', 'Dimensione', 'Durata', 'Aggiunto il', 'Riproduzioni', '/m/a.flac', '3.0 MB', '1:30']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await h.dispose(tester);
  });

  testWidgets('a saved streamed row has no path, format or «0.0 MB», but keeps the counters', (tester) async {
    final h = await _open(tester, _row(kind: 2, path: 'stream:youtube:abc', saved: true, format: '', size: 0));
    for (final gone in ['Percorso', 'Formato', 'Dimensione', 'stream:youtube:abc']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.textContaining('0.0 MB'), findsNothing);
    for (final t in ['Band', 'Alb', '1:30', 'Aggiunto il', 'Riproduzioni']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await h.dispose(tester);
  });

  testWidgets('a result not in the library shows only what is known', (tester) async {
    final h = await _open(tester, _row(kind: 2, path: 'stream:youtube:abc', format: '', size: 0));
    for (final gone in ['Percorso', 'Formato', 'Dimensione', 'Aggiunto il', 'Riproduzioni']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.text('1:30'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('an episode not downloaded (a URL) hides the file fields', (tester) async {
    final h = await _open(tester, _row(kind: 1, path: 'https://x/e.mp3', format: '', size: 0));
    expect(find.text('Percorso'), findsNothing);
    expect(find.text('Riproduzioni'), findsOneWidget);
    await h.dispose(tester);
  });
}
