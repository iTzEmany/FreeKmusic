// The «Schede» look of the settings (fase 256.6) and the Memory and Log cards of the index (256.8).
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/providers/jam_gate_providers.dart';
import 'package:codecore/providers/memory_providers.dart';
import 'package:codecore/providers/stream_providers.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:codecore/ui/screens/memory/memory_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void _phone(WidgetTester t, [double height = 3000]) {
  t.view.physicalSize = Size(400, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Finder _card(String id) => find.byKey(ValueKey('settings-card-$id'));

/// «Collegamenti avanzati» on Android with one paired device and one blocked one.
Future<Harness> _connections(WidgetTester t) async {
  _phone(t);
  debugIsAndroidOverride = true;
  addTearDown(() => debugIsAndroidOverride = null);
  final h = await Harness.create(t);
  final devices = TrustedDevices([
    const TrustedDevice(id: 'pc', name: 'PC di Marco', fingerprint: 'a1f309bc77d24e10ffee0011', pairedAt: 1),
  ]);
  await t.runAsync(() => h.store.writeTrustedDevicesRaw(devices.encode()));
  await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)));
  ProviderScope.containerOf(t.element(find.byType(SettingsPageView)))
      .read(jamGateProvider)
      .block('abcdefgh', 'Mario Blocked');
  await t.pumpAndSettle();
  return h;
}

void main() {
  testWidgets('«Jam sulla cassa» is not under the «Dispositivi» title', (t) async {
    final h = await _connections(t);
    final panel = find.ancestor(of: find.text('Jam sulla cassa'), matching: find.byType(SettingsGroup));
    expect(t.widget<SettingsGroup>(panel).title, isNull);
    expect(find.text('Dispositivi associati'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('paired devices come before the blocked ones, as in the registry', (t) async {
    final h = await _connections(t);
    expect(t.getTopLeft(find.text('PC di Marco')).dy, lessThan(t.getTopLeft(find.text('Mario Blocked')).dy));
    await h.dispose(t);
  });

  testWidgets('phone index: the ten cards of the mockup, in two columns, one node each', (t) async {
    _phone(t, 1600);
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    const ids = ['appearance', 'playback', 'library', 'memory', 'online', 'daylist', 'network', 'backup', 'about', 'log'];
    final at = [for (final id in ids) t.getTopLeft(_card(id))];
    for (var i = 0; i < ids.length; i += 2) {
      expect(at[i].dy, at[i + 1].dy, reason: ids[i]);
      expect(at[i].dx, lessThan(at[i + 1].dx), reason: ids[i]);
      if (i > 0) expect(at[i].dy, greaterThan(at[i - 1].dy), reason: ids[i]);
    }
    expect(_card('shortcuts'), findsNothing);
    final semantics = t.ensureSemantics();
    expect(find.semantics.byLabel(RegExp('^Memoria\nSpazio occupato dalla musica')), findsOne);
    semantics.dispose();
    await h.dispose(t);
  });

  testWidgets('the Memory card opens the screen, which has loaded and has a Back button', (t) async {
    _phone(t, 1600);
    final h = await Harness.create(t, tracks: 3);
    await h.pump(t, const Scaffold(body: SettingsScreen()), extraOverrides: [
      musicDiskSpaceProvider.overrideWith((_) async => null),
      streamCacheUsedProvider.overrideWith((_) async => 0),
      appDataUsageProvider.overrideWith((_) async => []),
    ]);
    await t.tap(_card('memory'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400)); // the route transition
    await pumpUntil(t, () => find.byType(CircularProgressIndicator).evaluate().isEmpty, reason: 'memory loaded');
    expect(find.byType(MemoryScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the Log card opens the log', (t) async {
    _phone(t, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(_card('log'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400)); // the route transition
    expect(find.byType(ActivityLogScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a chip jumps to its panel; «Altre opzioni» counts and names what is inside', (t) async {
    _phone(t, 500);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.appearance)));
    expect(find.textContaining('che servono di rado.'), findsOneWidget);
    expect(find.text('Barre sfocate'), findsOneWidget, reason: 'named in the box');
    final motion = find.text('Movimento');
    final before = t.getTopLeft(motion.last).dy;
    await t.ensureVisible(motion.first); // the chips scroll sideways
    await t.pump();
    await t.tap(motion.first);
    await t.pumpAndSettle();
    expect(t.getTopLeft(motion.last).dy, lessThan(before));
    await h.dispose(t);
  });

  testWidgets('the download choice opens from the bottom and ends with its footer', (t) async {
    _phone(t, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.online)));
    await t.tap(find.text('Qualità dei download'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.textContaining('Vale per tutti i download.'), findsOneWidget);
    await h.dispose(t);
  });
}
