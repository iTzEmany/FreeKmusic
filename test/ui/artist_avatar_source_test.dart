// Flipped by F-1609 (fase 255): artist photos come from one source (manual > downloaded > cover > initials) also in Highlights.
import 'package:codecore/core/artist_key.dart';
import 'package:codecore/core/clock.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/cover_ops.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/ui/screens/home/highlights_month.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  setUp(() => nowMsOverride = null);
  tearDown(() => nowMsOverride = null);

  final picked = artistImagesProvider.overrideWith((ref) => Stream.value({artistKey('Artist'): 'picked-key'}));

  testWidgets('ArtistAvatar: with artistKey the hand-picked image beats coverKey; without it coverKey is used', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, Column(children: [
      ArtistAvatar(key: const ValueKey('with'), name: 'Artist', size: 40, coverKey: 'cover-key', artistKey: artistKey('Artist')),
      const ArtistAvatar(key: ValueKey('without'), name: 'Artist', size: 40, coverKey: 'cover-key'),
      const ArtistAvatar(key: ValueKey('none'), name: 'Artist', size: 40),
    ]), extraOverrides: [picked]);
    await t.pump();
    String? keyOf(String k) => t.widget<CoverImage>(find.descendant(of: find.byKey(ValueKey(k)), matching: find.byType(CoverImage))).coverKey;
    expect(keyOf('with'), 'picked-key');
    expect(keyOf('without'), 'cover-key');
    expect(find.descendant(of: find.byKey(const ValueKey('none')), matching: find.byType(CoverImage)), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('none')), matching: find.text('A')), findsOneWidget, reason: 'monogram');
    await h.dispose(t);
  });

  testWidgets('Highlights «Artisti del mese» ignores artistKey: a hand-picked image is not shown, the avatar has no artistKey', (t) async {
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
    await h.pump(t, const HighlightsArtists(), extraOverrides: [picked]);
    final c = ProviderScope.containerOf(t.element(find.byType(HighlightsArtists)));
    await pumpUntil(t, () => c.read(monthPlaysProvider).hasValue);
    await pumpUntil(t, () => c.read(periodStatsProvider((year: false, y: 2026, m: 12))).hasValue);
    await t.pump();
    final avatar = t.widget<ArtistAvatar>(find.byType(ArtistAvatar));
    expect(avatar.name, 'Artist');
    expect(avatar.artistKey, isNull);
    expect(find.byType(CoverImage), findsNothing, reason: 'no cover in the test library and the picked image is never read');
    expect(find.descendant(of: find.byType(ArtistAvatar), matching: find.text('A')), findsOneWidget, reason: 'initials');
    await h.dispose(t);
  });
}
