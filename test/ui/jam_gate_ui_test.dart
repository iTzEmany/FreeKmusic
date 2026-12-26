import 'package:codecore/data/settings/jam_secret_store.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_gate_providers.dart';
import 'package:codecore/services/jam/jam_gate.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/providers/jam_request_list.dart';
import 'package:codecore/ui/screens/jam/jam_requests_sheet.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/widgets/duration_choice_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/jam_requests_fakes.dart' show jamTestNow, jamTestRequest, jamTestHosting;

/// Records the declined requests.
class _Jam extends JamController {
  _Jam(this.initial);
  final JamUiState initial;
  final declined = <String>[];
  @override
  JamUiState build() => initial;
  @override
  void decline(JamRequest req) => declined.add(req.id);
}

/// One waiting request; the actions are the real ones.
class _List extends JamRequestListNotifier {
  _List(this.request);
  final JamRequest request;
  @override
  JamRequestList build() => (requests: [request], waiting: 1);
}

void main() {
  final now = DateTime(2026, 1, 1, 12);
  JamGate newGate() => JamGate(MemoryJamSecretStore(), now: () => now);

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
  }

  /// The requests sheet on one request, with the real list actions over [gate].
  Future<_Jam> openSheet(WidgetTester t, JamGate gate, JamUiState state) async {
    final h = await Harness.create(t);
    final jam = _Jam(state);
    await h.pump(
        t,
        Builder(
            builder: (c) => Scaffold(
                body: TextButton(onPressed: () => showJamRequestsSheet(c), child: const Text('apri')))),
        extraOverrides: [
          jamGateProvider.overrideWithValue(gate),
          jamProvider.overrideWith(() => jam),
          jamRequestListProvider.overrideWith(() => _List(jamTestRequest('x', name: 'Telefono'))),
          jamClockProvider.overrideWithValue(() => jamTestNow),
        ]);
    await t.tap(find.text('apri'));
    await settle(t);
    await t.tap(find.byTooltip('Altro su Telefono'));
    await settle(t);
    return jam;
  }

  testWidgets('⋮ «Non disturbare» asks for a duration and suspends the sender', (t) async {
    final gate = newGate();
    final jam = await openSheet(t, gate, const JamUiState());
    await t.tap(find.text('Non disturbare per un po’'));
    await settle(t);
    // «Until the Jam ends» means nothing with no Jam running.
    expect(find.text('Fino alla fine della Jam'), findsNothing);
    await t.tap(find.text('15 minuti'));
    await settle(t);
    expect(gate.suspended.single.id, 'from-x');
    expect(gate.suspended.single.when, now.add(const Duration(minutes: 15)));
    expect(jam.declined, ['x']);
  });

  testWidgets('with a Jam running it can be suspended until the Jam ends', (t) async {
    final gate = newGate();
    await openSheet(t, gate, jamTestHosting());
    await t.tap(find.text('Non disturbare per un po’'));
    await settle(t);
    await t.tap(find.text('Fino alla fine della Jam'));
    await settle(t);
    expect(gate.suspended.single.when, isNull);
  });

  testWidgets('⋮ «Blocca» blocks the sender and declines', (t) async {
    final gate = newGate();
    final jam = await openSheet(t, gate, const JamUiState());
    await t.tap(find.text('Blocca'));
    await settle(t);
    expect(gate.blocked.single.name, 'Telefono');
    expect(jam.declined, ['x']);
  });

  testWidgets('settings list who joins without asking, and «Togli» removes them', (t) async {
    final gate = newGate();
    await gate.ready;
    gate.alwaysAccept('a', 'Tablet');
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
        extraOverrides: [jamGateProvider.overrideWithValue(gate)]);
    expect(find.text('Entrano senza chiedere'), findsOneWidget);
    await t.tap(find.text('Togli'));
    await t.pump();
    await t.pump();
    expect(gate.always, isEmpty);
    expect(find.text('Tablet'), findsNothing);
  });

  testWidgets('settings lists show blocked and suspended senders and Sblocca removes them', (t) async {
    final gate = newGate();
    await gate.ready; // loading drops the «until the Jam ends» suspensions
    gate
      ..block('a', 'Tablet')
      ..suspend('b', 'Telefono', null);
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
        extraOverrides: [jamGateProvider.overrideWithValue(gate)]);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Fino alla fine della Jam'), findsOneWidget);
    await t.tap(find.text('Sblocca').first);
    await t.pump();
    expect(gate.blocked, isEmpty);
    expect(find.text('Tablet'), findsNothing);
    await t.tap(find.text('Sblocca'));
    await t.pump();
    expect(gate.suspended, isEmpty);
    expect(find.text('Telefono'), findsNothing);
  });

  testWidgets('duration sheet: cancel chip only when asked, minutes and end pop their value', (t) async {
    final h = await Harness.create(t);
    int? got;
    Future<void> open(String? cancel) async {
      await h.pump(
        t,
        Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () async => got = await showDurationChoiceSheet(c,
                  title: 'T', endLabel: 'Fine', cancelLabel: cancel),
              child: const Text('apri'),
            ),
          ),
        ),
      );
      await t.tap(find.text('apri'));
      await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    }

    await open(null);
    expect(find.text('Annulla'), findsNothing);
    await t.tap(find.text('45 minuti'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(got, 45);
    await open('Annulla');
    await t.tap(find.text('Annulla'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(got, 0);
    await open(null);
    await t.tap(find.text('Fine'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(got, -1);
  });
}
