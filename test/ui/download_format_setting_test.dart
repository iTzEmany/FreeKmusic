// F-1627: the one «Qualità dei download» row and its bottom sheet.
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _row = 'Qualità dei download';

Future<(Harness, ProviderContainer, List<AppSettings>)> _pump(WidgetTester t) async {
  final h = await Harness.create(t);
  await h.pump(t, const Scaffold(body: DownloadChoiceTile()));
  final c = ProviderScope.containerOf(t.element(find.byType(DownloadChoiceTile)));
  final updates = <AppSettings>[];
  c.listen(settingsProvider, (_, s) => updates.add(s));
  return (h, c, updates);
}

void main() {
  testWidgets('the sheet explains the five choices; a pick writes the pair in one update', (t) async {
    final (h, c, updates) = await _pump(t);
    expect(find.text('M4A'), findsOneWidget);
    await t.tap(find.text(_row));
    await t.pumpAndSettle();
    for (final label in ['Originale', 'MP3 alta', 'MP3 leggera', 'Risparmia spazio']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.textContaining('senza convertirlo'), findsOneWidget);
    await t.tap(find.text('Risparmia spazio'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(updates.map((s) => (s.downloadFormat, s.downloadQuality)), [(DownloadFormat.original, AudioQuality.low)]);
    expect(find.text('Risparmia spazio'), findsOneWidget);
    await c.read(settingsProvider.notifier).flush();
    final stored = h.store.readSettings();
    expect((stored.downloadFormat, stored.downloadQuality), (DownloadFormat.original, AudioQuality.low));
    await h.dispose(t);
  });

  testWidgets('opening and closing writes nothing; tapping the ticked «≈» choice writes its exact pair', (t) async {
    final (h, c, updates) = await _pump(t);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(downloadQuality: AudioQuality.medium));
    await t.pumpAndSettle();
    updates.clear();
    await t.tap(find.text(_row));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(updates, isEmpty);

    await t.tap(find.text(_row));
    await t.pumpAndSettle();
    await t.tap(find.text('M4A').last);
    await t.pumpAndSettle();
    expect(updates.single.downloadQuality, AudioQuality.high);
    expect(updates.single.downloadFormat, DownloadFormat.m4a);
    await h.dispose(t);
  });
}
