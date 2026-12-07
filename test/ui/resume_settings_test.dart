import 'dart:convert';

import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/ui/screens/settings/resume_devices_tiles.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';

void main() {
  const channel = MethodChannel('codecore/audio');

  void fake(
    Map<String, Object?> reply, [
    List<String>? calls,
    bool companion = false,
    List<String> associated = const [],
  ]) => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (c) async {
        calls?.add(
          '${c.method}${c.arguments is String ? ' ${c.arguments}' : ''}',
        );
        return switch (c.method) {
          'bluetoothBonded' => reply,
          'companionSupported' => companion,
          'companionAssociations' => associated,
          'requestBluetoothPermission' => false,
          'companionAssociate' => true,
          'companionDisassociate' => true,
          _ => null,
        };
      });

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<(Harness, ProviderContainer)> pump(WidgetTester t) async {
    final h = await Harness.create(t);
    await h.pump(
      t,
      const Scaffold(body: SingleChildScrollView(child: ResumeDevicesTiles())),
    );
    await t.pumpAndSettle();
    return (
      h,
      ProviderScope.containerOf(t.element(find.byType(ResumeDevicesTiles))),
    );
  }

  testWidgets('lists the devices and saves each switch by address', (t) async {
    fake({
      'permission': true,
      'outputs': [
        {'name': 'JBL Flip', 'address': 'AA:01'},
        {'name': 'Auto', 'address': 'BB:02'},
      ],
    });
    final (h, c) = await pump(t);
    expect(find.text('JBL Flip'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    expect(
      t.widgetList<Switch>(find.byType(Switch)).every((s) => !s.value),
      isTrue,
    );
    await t.tap(find.text('Auto'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).resumeDevices, ['BB:02']);
    await t.tap(find.text('JBL Flip'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).resumeDevices, ['BB:02', 'AA:01']);
    await t.tap(find.text('Auto'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).resumeDevices, ['AA:01']);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride =
        null; // before the framework checks its variables
  });

  testWidgets('without the permission it asks for it', (t) async {
    final calls = <String>[];
    fake({'permission': false, 'outputs': []}, calls);
    final (h, _) = await pump(t);
    await t.tap(
      find.text('Serve il permesso Bluetooth per vedere i dispositivi'),
    );
    await t.pumpAndSettle();
    expect(calls, contains('requestBluetoothPermission'));
    await h.dispose(t);
    debugDefaultTargetPlatformOverride =
        null; // before the framework checks its variables
  });

  final one = {
    'permission': true,
    'outputs': [
      {'name': 'JBL Flip', 'address': 'AA:01'},
    ],
  };

  testWidgets('«Riprendi da solo» is hidden before Android 12', (t) async {
    fake(one);
    final (h, c) = await pump(t);
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(resumeDevices: ['AA:01']));
    await t.pumpAndSettle();
    expect(find.text('Riprendi da solo'), findsNothing);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('«Riprendi da solo» associates every chosen device', (t) async {
    final calls = <String>[];
    fake(one, calls, true);
    final (h, c) = await pump(t);
    expect(find.text('Riprendi da solo'), findsNothing); // nothing chosen yet
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(resumeDevices: ['AA:01']));
    await t.pumpAndSettle();
    await t.tap(find.text('Riprendi da solo'));
    await t.pumpAndSettle();
    expect(calls, contains('companionAssociate AA:01'));
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a failed read says so, not «no devices»', (t) async {
    fake({'permission': true, 'outputs': [], 'ok': false});
    final (h, _) = await pump(t);
    expect(find.text('Impossibile leggere i dispositivi Bluetooth'), findsOneWidget);
    expect(find.textContaining('Nessun dispositivo Bluetooth'), findsNothing);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a denied permission shows a hint', (t) async {
    fake({'permission': false, 'outputs': []});
    final (h, _) = await pump(t);
    await t.tap(find.text('Serve il permesso Bluetooth per vedere i dispositivi'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Permesso negato'), findsOneWidget);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a chosen device no longer listed stays, to be switched off', (t) async {
    fake({'permission': true, 'outputs': []});
    final (h, c) = await pump(t);
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(resumeDevices: ['ZZ:09']));
    await t.pumpAndSettle();
    expect(find.text('ZZ:09'), findsOneWidget);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('«Riprendi da solo» is on only when every chosen device has it', (t) async {
    fake(
      {
        'permission': true,
        'outputs': [
          {'name': 'A', 'address': 'AA:01'},
          {'name': 'B', 'address': 'BB:02'},
        ],
      },
      null,
      true,
      ['AA:01'],
    );
    final (h, c) = await pump(t);
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(resumeDevices: ['AA:01', 'BB:02']));
    await t.pumpAndSettle();
    final auto = find.ancestor(
      of: find.text('Riprendi da solo'),
      matching: find.byType(SwitchListTile),
    );
    expect(t.widget<SwitchListTile>(auto).value, isFalse);
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('un-choosing an associated device drops its association', (t) async {
    final calls = <String>[];
    fake(one, calls, true, ['AA:01']);
    final (h, c) = await pump(t);
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(resumeDevices: ['AA:01']));
    await t.pumpAndSettle();
    await t.tap(find.text('JBL Flip'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).resumeDevices, isEmpty);
    expect(calls, contains('companionDisassociate AA:01'));
    await h.dispose(t);
    debugDefaultTargetPlatformOverride = null;
  });

  test('resumeDevices stays out of the backup', () async {
    SharedPreferences.setMockInitialValues({
      'resumeDevices': ['AA:01'],
      'theme': 'oled',
    });
    final json = settingsToJson(await SharedPreferences.getInstance());
    expect(kDeviceBoundKeys, contains('resumeDevices'));
    expect(jsonEncode(json), isNot(contains('resumeDevices')));
    expect(json.containsKey('theme'), isTrue);
  });
}
