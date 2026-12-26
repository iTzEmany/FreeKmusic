// No row of a settings page is empty: an empty one would leave a stray hairline or a bare panel.
import 'package:codecore/core/audio/audio_prefs.dart' show TransitionMode;
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/providers/chinese_dictionary_providers.dart' show cedictPathProvider;
import 'package:codecore/providers/equalizer_providers.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheProvider;
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:codecore/providers/resume_on_connect_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/update_providers.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/core/theme/custom_theme.dart';
import 'package:codecore/providers/custom_themes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

void main() {
  for (final android in [true, false]) {
    for (final on in [false, true]) {
      testWidgets('every row has a height (android: $android, options on: $on)', (t) async {
        t.view.physicalSize = const Size(400, 4000);
        t.view.devicePixelRatio = 1;
        debugIsAndroidOverride = android;
        debugIsDesktopOverride = !android;
        addTearDown(() {
          t.view.reset();
          debugIsAndroidOverride = null;
          debugIsDesktopOverride = null;
        });
        final screens = <(SettingsPage, SettingsAdvanced?)>[
          for (final p in SettingsPage.values) (p, null),
          for (final a in SettingsAdvanced.values) (a.page, a),
        ];
        // The permission is granted in one state and denied in the other.
        const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (c) async => c.method == 'checkPermissionStatus' ? (on ? 0 : 1) : null,
        );
        addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
        final cache = StreamCache(tempDir('fkm_rows_cache_'));
        final cedict = tempFile('cedict.gz').path;
        for (final (page, advanced) in screens) {
          final h = await Harness.create(t);
          await h.pump(
            t,
            Scaffold(body: SettingsPageView(page, advanced: advanced)),
            extraOverrides: [
              equalizerProvider.overrideWithValue(null),
              streamCacheProvider.overrideWithValue(cache),
              cedictPathProvider.overrideWith((_) => cedict),
              releaseRepoProvider.overrideWithValue(on ? 'someone/app' : ''),
              companionAssociationsProvider.overrideWith((ref) => on ? <String>{} : null),
            ],
          );
          final container = ProviderScope.containerOf(t.element(find.byType(SettingsPageView)));
          if (on) {
            container.read(customThemesProvider.notifier).put(const CustomTheme(id: 'mine', name: 'Mio'));
          }
          container.read(settingsProvider.notifier).update(
            (s) => s.copyWith(
              offlineAuto: on,
              transition: on ? TransitionMode.crossfade : TransitionMode.gapless,
              resumeDevices: on ? ['AA:BB'] : const [],
              theme: on ? customThemeSettingValue('mine') : s.theme,
            ),
          );
          await t.pumpAndSettle();
          for (final e in settingsEntries) {
            final row = find.byKey(ValueKey('setting-${e.id}'));
            if (row.evaluate().isEmpty) continue;
            expect(t.getSize(row).height, greaterThan(0), reason: '${e.id} on $page $advanced');
          }
          for (final group in t.widgetList<SettingsGroup>(find.byType(SettingsGroup))) {
            expect(group.children, isNotEmpty, reason: '$page $advanced');
          }
          await h.dispose(t);
        }
      });
    }
  }
}
