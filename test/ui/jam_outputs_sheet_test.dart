import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/speaker_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/speaker_monitor.dart';
import 'package:codecore/ui/screens/jam/jam_outputs_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';

void main() {
  Future<SpeakerMonitor> pump(WidgetTester t, Harness h, {bool permission = true, Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    var requests = 0;
    final m = SpeakerMonitor(
      fetch: () async => BluetoothSnapshot(permission: permission),
      changed: const Stream.empty(),
      seen: const Stream.empty(),
      active: () async => false,
      request: () async => ++requests > 0,
    );
    await m.start();
    await h.pump(
      t,
      const Scaffold(body: SingleChildScrollView(child: SpeakerOutputTiles())),
      extraOverrides: [speakerMonitorProvider.overrideWithValue(m)],
    );
    return m;
  }

  testWidgets('switch is on by default and turns off', (t) async {
    final h = await Harness.create(t);
    final m = await pump(t, h);
    expect(find.text('Nessun dispositivo segnato finora'), findsOneWidget);
    expect(m.enabled, isTrue);
    await t.tap(find.byType(Switch).first);
    await t.pumpAndSettle();
    expect(m.enabled, isFalse);
    await h.dispose(t);
  });

  testWidgets('switch follows every tap and each change is notified', (t) async {
    final h = await Harness.create(t);
    final m = await pump(t, h);
    var ticks = 0;
    ProviderScope.containerOf(t.element(find.byType(SpeakerOutputTiles)))
        .listen(speakerChangesProvider, (_, _) => ticks++);
    final sw = find.byType(Switch).first;
    for (final want in [false, true]) {
      await t.tap(sw);
      await t.pumpAndSettle();
      expect(t.widget<Switch>(sw).value, want);
      expect(m.enabled, want);
    }
    expect(ticks, 2);
    await h.dispose(t);
  });

  testWidgets('lists the marked devices and changes one', (t) async {
    final h = await Harness.create(t);
    final m = await pump(t, h, prefs: {
      'speakerJam.answers': '{"aa":{"n":"JBL Flip","s":true},"bb":{"n":"Auto","s":false}}',
    });
    expect(find.text('JBL Flip'), findsOneWidget);
    expect(find.text('Cassa'), findsOneWidget);
    expect(find.text('Non è una cassa'), findsOneWidget);
    await t.tap(find.text('Auto'));
    await t.pumpAndSettle();
    expect(m.answers['bb']!.isSpeaker, isTrue);
    expect(find.text('Non è una cassa'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('permission row only after a refusal, and asks again', (t) async {
    final h = await Harness.create(t);
    final m = await pump(t, h, permission: false);
    expect(find.text('Permesso Bluetooth negato'), findsNothing);
    await m.declinePermission();
    await t.pumpAndSettle();
    expect(find.text('Permesso Bluetooth negato'), findsOneWidget);
    await t.tap(find.text('Permesso Bluetooth negato'));
    await t.pumpAndSettle();
    expect(m.permissionAsked, isTrue);
    await h.dispose(t);
  });

  testWidgets('the sheet names the output, the volume and the two delay buttons, under headings', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: JamOutputsSheet()), extraOverrides: [jamProvider.overrideWith(_Jam.new)]);
    expect(find.text('La Jam suona su Telefono di Anna'), findsOneWidget);
    expect(t.getSemantics(find.byType(Slider)).label, contains('Volume di Telefono di Anna'));
    expect(find.byTooltip('Riduci il ritardo audio'), findsOneWidget);
    expect(find.byTooltip('Aumenta il ritardo audio'), findsOneWidget);
    expect(find.textContaining('Se senti un’eco'), findsOneWidget);
    for (final title in ['Uscita audio', 'Volume', 'Ritardo audio']) {
      expect(t.getSemantics(find.text(title)).flagsCollection.isHeader, isTrue, reason: title);
    }
    await h.dispose(t);
  });

  testWidgets('one output: no delay to set', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: JamOutputsSheet()), extraOverrides: [jamProvider.overrideWith(_OneOutput.new)]);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('Ritardo audio'), findsNothing);
    await h.dispose(t);
  });
}

class _OneOutput extends JamController {
  @override
  JamUiState build() => const JamUiState(
    phase: JamPhase.active,
    role: JamRole.host,
    jam: JamState(version: 1, hostDeviceId: 'host', outputDeviceId: 'host'),
  );
}

class _Jam extends JamController {
  @override
  JamUiState build() => const JamUiState(
    phase: JamPhase.active,
    role: JamRole.host,
    jam: JamState(
      version: 1,
      hostDeviceId: 'host',
      outputDeviceId: 'peer',
      outputDeviceIds: ['host', 'peer'],
      participants: [JamParticipant(id: 'peer', name: 'Telefono di Anna')],
    ),
  );
}
