import 'dart:io' show Platform;

import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show genreMixProvider;
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_shots/support/shot_harness.dart';
import 'tolerant_comparator.dart';

// Phase 273: the genres of the mockup «Versione scelta», with its counts scaled down.
const _library = [
  ('Trap', 19), ('Rap italiano', 14), ('Drill', 4), ('Boom bap', 3), ('Conscious rap', 3), ('Cloud rap', 3),
  ('Indie pop', 14), ('Synth-pop', 12), ('Pop rock', 10), ('Alternative', 8), ('Hard rock', 6), ('House', 6), ('Techno', 4),
  ('Cantautori', 7), ('Alternative R&B', 4), ('Neo soul', 3), ('Jazz', 3), ('Classical', 2), ('Soundtrack', 1),
];

Future<void> _seed(Shot s) => s.tester.runAsync(() async {
  final ids = [
    for (final r in await s.h.db.customSelect('SELECT id FROM tracks ORDER BY id').get()) r.read<int>('id'),
  ];
  final genres = [for (final (g, n) in _library) ...List.filled(n, g)];
  // The seeded songs are copied until there is one for each genre; one more stays without.
  for (var i = ids.length; i < genres.length + 1; i++) {
    await s.h.db.customStatement(
      'INSERT INTO tracks (path, title, artist, album, album_key, cover_key, has_cover, format, size_bytes, mtime_ms, added_at, duration_ms) '
      "SELECT '/copy/$i.mp3', title, artist, album, album_key, cover_key, has_cover, format, size_bytes, mtime_ms, added_at, duration_ms "
      'FROM tracks WHERE id = ${ids[i % ids.length]}',
    );
  }
  await s.h.db.customStatement('DELETE FROM track_genres');
  final all = [
    for (final r in await s.h.db.customSelect('SELECT id FROM tracks ORDER BY id').get()) r.read<int>('id'),
  ];
  for (final (i, id) in all.indexed) {
    await s.h.db.customStatement('UPDATE tracks SET genre = ?, user_edited = 0 WHERE id = ?', [
      i < genres.length ? genres[i] : null,
      id,
    ]);
  }
  await GenrePickRepository(s.h.db).refresh();
});

void main() {
  if (!Platform.isLinux) return;

  setUpAll(() {
    TolerantComparator.install();
    coverImageStub = (key) => ColoredBox(color: Color(0xFF000000 | (key.hashCode & 0xFFFFFF) | 0x303030));
  });
  tearDownAll(() => coverImageStub = null);

  final noMix = genreMixProvider.overrideWith((ref, f) => const Stream.empty());

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget screen, {
    ShotSize size = ShotSize.phone,
    double scale = 1,
    AppThemeId theme = AppThemeId.notte,
    bool closed = false,
  }) => withShot(tester, size, (s) async {
    await _seed(s);
    if (closed) await tester.runAsync(() => s.h.store.writeGenreStylesOpen(false));
    await s.show(screen, textScale: scale, theme: theme, extra: [noMix]);
    await s.show(screen, textScale: scale, theme: theme, extra: [noMix]);
    await s.expectGolden('genres_$name.png');
  });

  const page = GenreScreen(genre: 'hiphop', style: 'hiphop.trap');
  testWidgets('list', (t) => shot(t, 'list', const LibraryGenresScreen()));
  testWidgets('page open', (t) => shot(t, 'page_open', page));
  testWidgets('page closed', (t) => shot(t, 'page_closed', page, closed: true));
  testWidgets('list 200%', (t) => shot(t, 'list_200', const LibraryGenresScreen(), scale: 2));
  testWidgets('page 200%', (t) => shot(t, 'page_200', page, scale: 2, closed: true));
  testWidgets('list light', (t) => shot(t, 'list_light', const LibraryGenresScreen(), theme: AppThemeId.chiaro));
  testWidgets('page light', (t) => shot(t, 'page_light', page, theme: AppThemeId.chiaro));
  testWidgets('desktop', (t) => shot(t, 'desktop', const LibraryGenresScreen(), size: ShotSize.desktop));
}
