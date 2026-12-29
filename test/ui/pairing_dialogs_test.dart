// The request dialog closes once and only itself: a second pop would reach the root route and quit the app.
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/share/pairing.dart';
import 'package:codecore/ui/screens/share/pairing_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(active: true);
  @override
  bool acceptPairing(PairRequest r) {
    r.state = PairState.accepted;
    return true;
  }

  @override
  void rejectPairing(PairRequest r) => r.state = PairState.rejected;
}

PairRequest _request(PairState state) => PairRequest(
    id: 'r', deviceId: 'd', name: 'Pc', fingerprint: 'a1f309bc77d24e10ffee0011', pin: '123456', expiresAt: DateTime(2030))
  ..state = state;

void main() {
  var rootPops = 0;

  Future<Harness> open(WidgetTester t, PairRequest r, {bool overSheet = false}) async {
    rootPops = 0;
    final h = await Harness.create(t);
    await h.pump(
      t,
      PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, _) => rootPops++,
        child: const Scaffold(body: Text('below')),
      ),
      extraOverrides: [shareHubProvider.overrideWith(_Hub.new)],
    );
    final context = t.element(find.text('below'));
    if (overSheet) {
      showModalBottomSheet<void>(context: context, builder: (_) => const SizedBox(height: 200, child: Text('sheet')));
      await _settle(t);
    }
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => PairRequestDialog(request: r));
    await _settle(t);
    return h;
  }

  for (final overSheet in [false, true]) {
    for (final (name, button, state) in [
      ('Rifiuta', 'Rifiuta', PairState.waiting),
      ('Conferma', 'Conferma', PairState.pinOk),
    ]) {
      testWidgets('$name ${overSheet ? 'over a sheet' : 'on the root route'} pops only the dialog', (t) async {
        final h = await open(t, _request(state), overSheet: overSheet);
        // Just before a poll tick, so the tick runs while the dialog is still animating out.
        await t.pump(const Duration(milliseconds: 200));
        await t.tap(find.text(button));
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 25));
        }
        expect(find.byType(PairRequestDialog), findsNothing);
        expect(rootPops, 0);
        expect(find.text('sheet'), overSheet ? findsOneWidget : findsNothing);
        await h.dispose(t);
      });
    }
  }

  for (final state in [PairState.expired, PairState.blocked]) {
    testWidgets('${state.name}: the dialog closes once', (t) async {
      final r = _request(PairState.waiting);
      final h = await open(t, r, overSheet: true);
      r.state = state;
      for (var i = 0; i < 80; i++) {
        await t.pump(const Duration(milliseconds: 25));
      }
      expect(find.byType(PairRequestDialog), findsNothing);
      expect(find.text('sheet'), findsOneWidget);
      expect(rootPops, 0);
      await h.dispose(t);
    });
  }

  testWidgets('with a route on top, that route stays and the dialog goes once it is closed', (t) async {
    final r = _request(PairState.waiting);
    final h = await open(t, r);
    final nav = Navigator.of(t.element(find.byType(PairRequestDialog)));
    showDialog<void>(context: nav.context, builder: (_) => const Text('on top'));
    await _settle(t);
    r.state = PairState.expired;
    await _settle(t);
    expect(find.text('on top'), findsOneWidget);
    nav.pop();
    await _settle(t);
    await _settle(t);
    expect(find.byType(PairRequestDialog), findsNothing);
    expect(rootPops, 0);
    await h.dispose(t);
  });
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 30; i++) {
    await t.pump(const Duration(milliseconds: 25));
  }
}
