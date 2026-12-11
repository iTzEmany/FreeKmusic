import 'dart:io' show Platform;

import 'package:codecore/app.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/providers/settings_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  for (final desktop in [true, false]) {
    testWidgets('saved fontScale 1.15 applies on ${desktop ? "desktop (phase 186, F-607)" : "phone"}', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      debugIsDesktopOverride = desktop;
      addTearDown(() {
        tester.view.reset();
        debugIsDesktopOverride = null;
      });
      final h = await Harness.create(tester, tracks: 1);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const CodecoreApp()));
      await tester.pump(const Duration(milliseconds: 200));
      ProviderScope.containerOf(tester.element(find.byType(CodecoreApp)))
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(fontScale: 1.15));
      await tester.pump(const Duration(milliseconds: 600));
      final scaler = MediaQuery.textScalerOf(tester.element(find.byType(Scaffold).first));
      expect(scaler.scale(10), closeTo(11.5, 0.01));
      await h.dispose(tester);
    });
  }

  // The smallest choice and a scale above the largest one (1.15): the scale
  // is applied linearly, so the values in between add nothing.
  for (final scale in [0.9, 1.5]) {
    testWidgets('app builds without errors at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 3);
      await tester.pumpWidget(ProviderScope(
          overrides: h.overrides, child: const CodecoreApp()));
      await tester.pump(const Duration(milliseconds: 200));
      final container =
          ProviderScope.containerOf(tester.element(find.byType(CodecoreApp)));
      container
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(fontScale: scale));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      await pumpUntil(tester, () => find.text('Libreria').evaluate().isNotEmpty, reason: 'the shell is built');
      await tester.tap(find.text('Libreria'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Tutti i brani'));
      // The list query is real I/O: poll (slow Windows runner) instead of a fixed wait.
      for (var i = 0; i < 50 && find.text('Song 0').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      if (find.text('Song 0').evaluate().isEmpty) {
        // Diagnostics for the Windows-only failure (phase 188); silent when the text is there.
        final rows = await tester.runAsync(() => h.db.customSelect(
            'SELECT id, path, missing, ignored, hidden_by_folder, kind, folder_id FROM tracks').get());
        final listed = await tester.runAsync(() => TrackRepository(h.db).watchTracks().first);
        // ignore: avoid_print
        print('DIAG os=${Platform.operatingSystem}\nDIAG rows=${rows?.map((r) => r.data).toList()}\n'
            'DIAG watchTracks=${listed?.map((t) => t.title).toList()}\n'
            'DIAG exception=${tester.takeException()}\n'
            'DIAG texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).take(40).toList()}');
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Song 0'), findsOneWidget);
      await h.dispose(tester);
    });
  }

  test('the app text scaler is equal when rebuilt with the same values', () {
    // An unequal scaler on every rebuild relayouts every Text (Pallino schede 3 % → 12 %).
    const a = AppTextScaler(TextScaler.noScaling, 1.15);
    expect(a, const AppTextScaler(TextScaler.noScaling, 1.15));
    expect(a.clamp(maxScaleFactor: 2), const AppTextScaler(TextScaler.noScaling, 1.15).clamp(maxScaleFactor: 2));
    expect(a == const AppTextScaler(TextScaler.noScaling, 1.0), isFalse);
  });
}
