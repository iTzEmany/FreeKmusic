import 'package:codecore/providers/jam_request_list.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/ui/screens/jam/jam_request_card.dart';
import 'package:codecore/ui/screens/jam/jam_requests_counter.dart';
import 'package:codecore/ui/screens/jam/jam_requests_notice.dart';
import 'package:codecore/ui/screens/jam/jam_requests_sheet.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/jam_requests_fakes.dart';

void main() {
  List<JamRequest> four() => [
        jamTestRequest('Sara', friend: true, ago: 48),
        jamTestRequest('Paolo', ago: 80),
        jamTestRequest('Dario', remote: true, ago: 19),
        jamTestRequest('Elena', remote: true, ago: 2),
      ];

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
  }

  /// A page with the counter, behind the shell's listener.
  Future<Harness> pumpPage(WidgetTester t, FakeRequestList list, FakeRequestsJam jam,
      {DateTime Function()? now, double textScale = 1, Size size = const Size(360, 1400)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(
      t,
      JamRequestsListener(
        child: Scaffold(
          appBar: AppBar(actions: const [JamRequestsCounter()]),
          body: Builder(
            // At the bottom: the notice lies over the top of the page.
            builder: (c) => Align(
              alignment: Alignment.bottomCenter,
              child: TextButton(onPressed: () => showJamRequestsSheet(c), child: const Text('apri')),
            ),
          ),
        ),
      ),
      extraOverrides: jamRequestOverrides(list, jam, now: now),
      textScale: textScale,
    );
    await settle(t);
    return h;
  }

  Future<void> openSheet(WidgetTester t) async {
    await t.tap(find.text('apri'));
    await settle(t);
  }

  testWidgets('four requests in order, with the time left; one accepted, one declined', (t) async {
    final list = FakeRequestList(four());
    final h = await pumpPage(t, list, FakeRequestsJam(jamTestHosting()));
    await openSheet(t);
    final names = [for (final c in t.widgetList<JamRequestCard>(find.byType(JamRequestCard))) c.request.fromName];
    expect(names, ['Sara', 'Paolo', 'Dario', 'Elena']);
    expect(find.text('Richieste d’ingresso (4)'), findsOneWidget);
    expect(find.text('Vogliono entrare nella tua Jam.'), findsOneWidget);
    expect(find.text('4:12'), findsOneWidget);
    expect(find.text('scade a breve'), findsNWidgets(2)); // the two remote ones
    expect(find.text('Amico'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Accetta Sara'));
    await settle(t);
    await t.tap(find.bySemanticsLabel('Rifiuta Paolo'));
    await settle(t);
    expect(list.log, ['accept Sara', 'decline Paolo']);
    expect(find.text('Richieste d’ingresso (2)'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('closing outside, by Back or the ✕ answers nothing; the counter reopens', (t) async {
    final list = FakeRequestList(four());
    final h = await pumpPage(t, list, FakeRequestsJam());
    for (final close in [
      () => t.tapAt(const Offset(10, 10)),
      () => t.binding.handlePopRoute(),
      () => t.tap(find.byTooltip('Chiudi')),
    ]) {
      await t.tap(find.bySemanticsLabel('4 richieste d’ingresso'));
      await settle(t);
      expect(find.byType(JamRequestCard), findsNWidgets(4));
      await close();
      await settle(t);
      expect(find.byType(JamRequestCard), findsNothing);
    }
    expect(list.log, isEmpty);
    await h.dispose(t);
  });

  testWidgets('with no Jam it says «avviare»; «entrare» follows the live state', (t) async {
    final jam = FakeRequestsJam();
    final h = await pumpPage(t, FakeRequestList([jamTestRequest('Paolo')]), jam);
    await openSheet(t);
    expect(find.text('Vuole avviare una Jam: la musica parte da questo dispositivo.'), findsOneWidget);
    jam.state = jamTestHosting();
    await settle(t);
    expect(find.text('Vuole entrare nella tua Jam.'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('an expired or cancelled request stays, off, until removed', (t) async {
    var now = jamTestNow;
    final a = jamTestRequest('Paolo'), b = jamTestRequest('Dario', remote: true);
    final list = FakeRequestList([a, b]);
    final h = await pumpPage(t, list, FakeRequestsJam(), now: () => now);
    await openSheet(t);
    expect(find.text('5:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1)); // the tick redraws
    expect(find.text('4:59'), findsOneWidget);

    b.status = JamRequestStatus.expired;
    a.status = JamRequestStatus.cancelled;
    list.show([b]);
    await settle(t);
    expect(find.text('Richiesta annullata'), findsOneWidget);
    expect(find.textContaining('Scaduta alle'), findsOneWidget);
    expect(find.text('Accetta'), findsNothing);
    list.show([]); // the host forgot it
    await settle(t);
    expect(find.byType(JamRequestCard), findsNWidgets(2));

    await t.tap(find.text('Rimuovi dall’elenco').first);
    await settle(t);
    await t.tap(find.text('Rimuovi dall’elenco'));
    await settle(t);
    expect(find.text('Nessuna richiesta'), findsOneWidget);
    expect(find.text('Invita'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('somebody who asks again has one card, also after it is answered', (t) async {
    final a = jamTestRequest('Paolo');
    final list = FakeRequestList([a]);
    final h = await pumpPage(t, list, FakeRequestsJam());
    await openSheet(t);
    a.status = JamRequestStatus.cancelled;
    list.show([jamTestRequest('Paolo2', name: 'Paolo', from: 'Paolo')]);
    await settle(t);
    expect(find.byType(JamRequestCard), findsOneWidget);
    await t.tap(find.text('Rifiuta'));
    await settle(t);
    expect(find.byType(JamRequestCard), findsNothing);
    await h.dispose(t);
  });

  testWidgets('«Accetta sempre» is offered for a friend only', (t) async {
    final list = FakeRequestList([jamTestRequest('Sara', friend: true), jamTestRequest('Paolo')]);
    final h = await pumpPage(t, list, FakeRequestsJam());
    await openSheet(t);
    await t.tap(find.byTooltip('Altro su Paolo'));
    await settle(t);
    expect(find.text('Accetta sempre'), findsNothing);
    expect(find.text('Non disturbare per un po’'), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await settle(t);
    await t.tap(find.byTooltip('Altro su Sara'));
    await settle(t);
    await t.tap(find.text('Accetta sempre'));
    await settle(t);
    expect(list.log, ['always Sara']);
    await h.dispose(t);
  });

  testWidgets('while another accept starts the Jam the accept buttons are off', (t) async {
    final list = FakeRequestList([jamTestRequest('Paolo')]);
    final h = await pumpPage(t, list, FakeRequestsJam()..starting = true);
    await openSheet(t);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(t.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);
    await h.dispose(t);
  });

  testWidgets('a full Jam says so and accepts nobody new', (t) async {
    final h = await pumpPage(t, FakeRequestList([jamTestRequest('Paolo')]), FakeRequestsJam(jamTestHosting(5)));
    await openSheet(t);
    expect(find.text('La Jam è piena'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await h.dispose(t);
  });

  testWidgets('one sheet only; one notice for every request, gone once looked at', (t) async {
    final list = FakeRequestList([]);
    final h = await pumpPage(t, list, FakeRequestsJam(jamTestHosting()));
    expect(find.byType(MaterialBanner), findsNothing);
    list.show([jamTestRequest('Sara'), jamTestRequest('Paolo')]);
    await settle(t);
    expect(find.byType(MaterialBanner), findsOneWidget);
    expect(find.text('2 richieste per entrare'), findsOneWidget);
    expect(find.text('Sara, Paolo'), findsOneWidget);
    await t.pump(const Duration(minutes: 1)); // it does not go away by itself
    expect(find.byType(MaterialBanner), findsOneWidget);

    await t.tap(find.text('Vedi'));
    await settle(t);
    final context = t.element(find.byType(JamRequestsListener));
    showJamRequestsSheet(context);
    await settle(t);
    expect(find.byType(JamRequestCard), findsNWidgets(2));
    await t.tap(find.byTooltip('Chiudi'));
    await settle(t);
    expect(find.byType(MaterialBanner), findsNothing);

    list.show([...list.state.requests, jamTestRequest('Dario')]);
    await settle(t);
    expect(find.byType(MaterialBanner), findsOneWidget);
    list.show([]);
    await settle(t);
    expect(find.byType(MaterialBanner), findsNothing);
    await h.dispose(t);
  });

  testWidgets('open() asked before the shell is up opens the sheet, once', (t) async {
    final h = await Harness.create(t);
    final overrides = jamRequestOverrides(FakeRequestList([jamTestRequest('Paolo')]), FakeRequestsJam());
    final mounted = ValueNotifier(false);
    addTearDown(mounted.dispose);
    await h.pump(
      t,
      ValueListenableBuilder(
        valueListenable: mounted,
        builder: (_, up, _) =>
            up ? const JamRequestsListener(child: Scaffold()) : const Scaffold(body: Text('boot')),
      ),
      extraOverrides: overrides,
    );
    final container = ProviderScope.containerOf(t.element(find.text('boot')));
    container.read(jamRequestsOpenProvider.notifier).open();
    mounted.value = true;
    await settle(t);
    expect(find.byType(JamRequestCard), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    mounted.value = false;
    await settle(t);
    mounted.value = true;
    await settle(t);
    expect(find.byType(JamRequestCard), findsNothing);
    container.read(jamRequestsOpenProvider.notifier).open();
    await settle(t);
    expect(find.byType(JamRequestCard), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('no overflow at 200 % text, long names on one line', (t) async {
    final list = FakeRequestList([
      jamTestRequest('a', name: 'Telefono di Sara Maria Antonietta Neri\nseconda riga', friend: true),
      jamTestRequest('b', remote: true, ago: 30),
    ]);
    final h = await pumpPage(t, list, FakeRequestsJam(jamTestHosting()), textScale: 2, size: const Size(360, 740));
    await openSheet(t);
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView).last, const Offset(0, -500));
    await settle(t);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('the notice lies over the page on one row, pushing nothing (393x873)', (t) async {
    final list = FakeRequestList([]);
    final h = await pumpPage(t, list, FakeRequestsJam(jamTestHosting()), size: const Size(393, 873));
    final before = t.getRect(find.text('apri'));
    list.show([jamTestRequest('Sara'), jamTestRequest('Paolo'), jamTestRequest('Dario')]);
    await settle(t);
    expect(t.getRect(find.text('apri')), before);
    final see = t.getRect(find.widgetWithText(FilledButton, 'Vedi'));
    final title = t.getRect(find.text('3 richieste per entrare'));
    expect(see.left, greaterThan(title.left));
    expect(see.top, lessThan(title.bottom), reason: 'same row');
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('the sheet is as tall as its content, up to 85 %', (t) async {
    final list = FakeRequestList([jamTestRequest('Paolo')]);
    final h = await pumpPage(t, list, FakeRequestsJam(), size: const Size(393, 873));
    await openSheet(t);
    double height() => t.getSize(find.byType(PanelShell)).height;
    expect(height(), lessThan(873 * 0.5));
    list.show([for (var i = 0; i < 8; i++) jamTestRequest('P$i')]);
    await settle(t);
    expect(height(), moreOrLessEquals(873 * 0.85, epsilon: 1));
    list.show([]);
    await settle(t);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  for (final (waiting, stays) in [(1, false), (2, true)]) {
    testWidgets('the accept that starts the Jam ${stays ? 'stays on the sheet while others wait' : 'opens it'}', (t) async {
      final jam = FakeRequestsJam();
      final list = _Starts([for (var i = 0; i < waiting; i++) jamTestRequest('P$i')], jam);
      final h = await pumpPage(t, list, jam);
      await openSheet(t);
      await t.tap(find.bySemanticsLabel('Accetta P0'));
      await settle(t);
      await settle(t);
      expect(find.byType(JamScreen), stays ? findsNothing : findsOneWidget);
      expect(find.byType(PanelShell), stays ? findsOneWidget : findsNothing);
      await h.dispose(t);
    });
  }
}

/// The first accept starts the Jam.
class _Starts extends FakeRequestList {
  _Starts(super.initial, this.jam);
  final FakeRequestsJam jam;
  @override
  Future<void> accept(JamRequest r) async {
    await super.accept(r);
    jam.state = jamTestHosting();
  }
}
