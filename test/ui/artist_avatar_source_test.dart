// F-1609/F-1610 (fase 255): one order for artist pictures (manual > downloaded photo > cover > initials).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/artist_key.dart';
import 'package:codecore/core/clock.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/cover_ops.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/services/covers/artist_photo_service.dart';
import 'package:codecore/ui/screens/home/highlights_month.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

void main() {
  setUp(() => nowMsOverride = null);
  tearDown(() {
    nowMsOverride = null;
    coverImageStub = null;
  });

  final key = artistKey('Artist');
  final photo = ArtistPhotoService.coverKeyOf(key);
  final picked = artistImagesProvider.overrideWith((ref) => Stream.value({key: 'picked-key'}));

  Finder shown(String k) => find.byKey(ValueKey('img-$k'));

  /// A covers folder with one file per key; the stub draws which one is shown.
  Directory covers(List<String> keys) {
    coverImageStub = (k) => SizedBox(key: ValueKey('img-$k'));
    final dir = tempDir();
    for (final k in keys) {
      File('${dir.path}/$k.jpg').writeAsBytesSync(const [0]);
    }
    return dir;
  }

  ArtistAvatar avatar({bool downloadedPhoto = true}) => ArtistAvatar(
    name: 'Artist',
    size: 40,
    coverKey: 'cover-key',
    artistKey: key,
    downloadedPhoto: downloadedPhoto,
  );

  for (final (name, files, expected) in [
    ('the hand-picked image beats the photo and the cover', ['picked-key', photo, 'cover-key'], 'picked-key'),
    ('the downloaded photo beats the cover', [photo, 'cover-key'], photo),
    ('the cover when there is no photo', ['cover-key'], 'cover-key'),
    ('initials when there is nothing', <String>[], null),
  ]) {
    testWidgets('ArtistAvatar: $name', (t) async {
      final h = await Harness.create(t);
      h.coversDir = covers(files);
      await h.pump(t, Center(child: avatar()), extraOverrides: [picked]);
      await t.pump();
      for (final k in ['picked-key', photo, 'cover-key']) {
        expect(shown(k), k == expected ? findsOneWidget : findsNothing, reason: k);
      }
      expect(find.text('A'), expected == null ? findsOneWidget : findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('ArtistAvatar without downloadedPhoto (Library) never shows the photo', (t) async {
    final h = await Harness.create(t);
    h.coversDir = covers([photo, 'cover-key']);
    await h.pump(t, Center(child: avatar(downloadedPhoto: false)));
    expect(shown('cover-key'), findsOneWidget);
    expect(shown(photo), findsNothing);
    await h.dispose(t);
  });

  testWidgets('a photo cleared with the covers falls to the initials', (t) async {
    final h = await Harness.create(t);
    final dir = covers([photo]);
    h.coversDir = dir;
    await h.pump(t, Center(child: avatar()));
    expect(shown(photo), findsOneWidget);
    File('${dir.path}/$photo.jpg').deleteSync();
    ProviderScope.containerOf(t.element(find.byType(ArtistAvatar))).invalidate(coverIndexProvider);
    await t.pump();
    expect(shown(photo), findsNothing);
    expect(find.text('A'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a picture that does not decode falls to the next source', (t) async {
    final dir = tempDir();
    File('${dir.path}/picked-key.jpg').writeAsBytesSync(const [1, 2, 3]);
    File('${dir.path}/$photo.png').writeAsBytesSync(
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='),
    );
    final h = await Harness.create(t);
    h.coversDir = dir;
    await h.pump(t, Center(child: avatar()), extraOverrides: [picked]);
    await pumpUntil(t, () => find.byWidgetPredicate((w) => w is RawImage && w.image != null).evaluate().isNotEmpty);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('Highlights «Artisti del mese» shows a hand-picked image as the Library does', (t) async {
    final now = DateTime(2026, 12, 15, 9);
    nowMsOverride = () => now.millisecondsSinceEpoch;
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 3);
    final tracks = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final repo = PlayHistoryRepository(h.db);
    await t.runAsync(() async {
      for (var i = 0; i < 12; i++) {
        await repo.start(tracks[i % 3].id, DateTime(2026, 12, 1, 12, i).millisecondsSinceEpoch, msPlayed: 60000);
      }
    });
    h.coversDir = covers(['picked-key']);
    await h.pump(t, const HighlightsArtists(), extraOverrides: [picked]);
    final c = ProviderScope.containerOf(t.element(find.byType(HighlightsArtists)));
    await pumpUntil(t, () => c.read(monthPlaysProvider).hasValue);
    await pumpUntil(t, () => c.read(periodStatsProvider((year: false, y: 2026, m: 12))).hasValue);
    await t.pump();
    final face = t.widget<ArtistAvatar>(find.byType(ArtistAvatar));
    expect((face.artistKey, face.downloadedPhoto), (key, true));
    expect(shown('picked-key'), findsOneWidget);
    await h.dispose(t);
  });
}
