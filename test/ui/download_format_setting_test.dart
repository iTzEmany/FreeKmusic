// F-1627: the one «Qualità dei download» row and its bottom sheet.
import 'package:codecore/core/online/download_choice.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:codecore/ui/screens/settings/settings_summaries.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // The two raw keys: the reading of an unknown value would look the same.
    final prefs = await SharedPreferences.getInstance();
    expect((prefs.get('downloadFormat'), prefs.get('downloadQuality')), ('original', 'low'));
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

  testWidgets('the ticked radio is the current choice; arrows only move, Enter picks', (t) async {
    final (h, c, updates) = await _pump(t);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(downloadFormat: DownloadFormat.m4a));
    await t.pumpAndSettle();
    updates.clear();
    await t.tap(find.text(_row));
    await t.pumpAndSettle();
    final group = find.byType(RadioGroup<DownloadChoice>);
    expect(t.widget<RadioGroup<DownloadChoice>>(group).groupValue, DownloadChoice.m4a);
    final semantics = t.ensureSemantics();
    expect(t.getSemantics(find.widgetWithText(RadioListTile<DownloadChoice>, 'M4A')), isSemantics(isChecked: true));
    semantics.dispose();

    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    for (final key in [LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowUp]) {
      await t.sendKeyEvent(key);
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget, reason: key.keyLabel);
      expect(updates, isEmpty, reason: key.keyLabel);
    }
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(updates, hasLength(1));
    expect(updates.single.downloadFormat, isNot(DownloadFormat.m4a), reason: 'the arrows moved');
    await h.dispose(t);
  });

  testWidgets('Space picks the focused choice', (t) async {
    final (h, _, updates) = await _pump(t);
    await t.tap(find.text(_row));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(updates.single.downloadFormat, isNot(DownloadFormat.original));
    await h.dispose(t);
  });

  testWidgets('the Online summary reads (original, low) as Risparmia spazio', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, Scaffold(body: Consumer(builder: (c, ref, _) => Text(settingsSummary(c, ref, SettingsPage.online)))));
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(downloadFormat: DownloadFormat.original, downloadQuality: AudioQuality.low));
    await t.pumpAndSettle();
    expect(find.textContaining('Risparmia spazio'), findsOneWidget);
    await h.dispose(t);
  });
}
