// Offline automatico UI (phase 175.5): settings, activity section (R-329…R-332, R-336); the playlist choice is in offline_choice_test.
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart' show OfflineList;
import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/providers/offline_providers.dart';
import 'package:codecore/services/offline/offline_runner.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/ui/screens/activity/offline_section.dart';
import 'package:codecore/ui/screens/settings/offline_tiles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/app_harness.dart';

class _Net extends NetworkProbe {
  _Net(this.metered) : super(android: false);
  final bool metered;
  bool Function() onlineNow = () => true;
  @override
  Future<NetworkKind> current() async => NetworkKind(metered: metered, online: onlineNow());
}

class _FakeRunner extends Fake implements OfflineRunner {
  _FakeRunner(this.order);
  final List<String> order;
  @override
  Future<void> halt() async => order.add('halt');
  @override
  Future<void> poke({bool force = false}) async {}
}

const k1 = 'youtube:aaaaaaaaaaa', k2 = 'youtube:bbbbbbbbbbb';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('offui'));
  tearDown(() => tmp.deleteSync(recursive: true));

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Pumps (the clear has fake timers too) and gives real time until [done] holds: no fixed sleep a loaded machine outruns.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (!done() && DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
  }

  Future<void> seed(WidgetTester tester, Harness h, {int n = 2}) => tester.runAsync(() async {
    final root = Directory(p.join(tmp.path, 'offline'))..createSync();
    for (var i = 0; i < n; i++) {
      final name = 'f$i.m4a';
      File(p.join(root.path, name)).writeAsBytesSync(List.filled(1000, 1));
      await OfflineRepository(h.db).upsert(i == 0 ? k1 : k2, fileName: name, bytes: 1000, source: 0);
    }
  });

  ProviderContainer cont(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
  List<Override> roots() => [offlineRootProvider.overrideWithValue(() async => Directory(p.join(tmp.path, 'offline')))];

  testWidgets('the switch and the list toggles are saved; the cap slider is shown only when on (R-329)', (
    tester,
  ) async {
    phone(tester);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: roots(),
    );
    await settle(tester);
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.text('Offline automatico'));
    await tester.pump();
    expect(cont(tester).read(settingsProvider).offlineAuto, isTrue);
    expect(find.byType(Slider), findsOneWidget);
    await tester.tap(find.text('Daylist del momento'));
    await tester.pump();
    expect(cont(tester).read(settingsProvider).offlineLists, [OfflineList.favorites, OfflineList.recent]);
    await tester.tap(find.text('Daylist del momento'));
    await tester.pump();
    expect(cont(tester).read(settingsProvider).offlineLists, containsAll(OfflineList.values));
    await tester.drag(find.byType(Slider), const Offset(-400, 0));
    await tester.pump();
    expect(cont(tester).read(settingsProvider).offlineCapMb, 256);
    await h.dispose(tester);
  });

  testWidgets('the battery notice comes on the first switch-on only (R-331)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: roots(),
    );
    await settle(tester);
    await tester.tap(find.text('Offline automatico'));
    await tester.pump();
    expect(find.text('Scaricare in automatico consuma batteria'), findsOneWidget);
    expect(cont(tester).read(settingsProvider).offlineBatteryNoticeSeen, isTrue);
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first)).clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offline automatico')); // off
    await tester.pump();
    await tester.tap(find.text('Offline automatico')); // on again
    await tester.pump();
    expect(find.text('Scaricare in automatico consuma batteria'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Svuota» empties the area: rows and files gone (R-336)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    await seed(tester, h);
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: roots(),
    );
    await settle(tester);
    expect(find.textContaining('Offline:'), findsOneWidget);
    await tester.tap(find.text('Svuota'));
    await tester.pump();
    expect(find.text("Svuotare l'area Offline? I brani torneranno in streaming."), findsOneWidget);
    await tester.tap(find.text('Svuota').last);
    await until(tester, () => Directory(p.join(tmp.path, 'offline')).listSync().isEmpty);
    await settle(tester);
    expect(await tester.runAsync(() => OfflineRepository(h.db).all()), isEmpty);
    expect(Directory(p.join(tmp.path, 'offline')).listSync(), isEmpty);
    expect(find.text('Area Offline svuotata'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Svuota» stops the download in flight before clearing (R-336)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    await seed(tester, h);
    final order = <String>[];
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: [...roots(), offlineRunnerProvider.overrideWithValue(_FakeRunner(order))],
    );
    await settle(tester);
    await tester.tap(find.text('Svuota'));
    await tester.pump();
    await tester.tap(find.text('Svuota').last);
    await until(tester, () => order.isNotEmpty && Directory(p.join(tmp.path, 'offline')).listSync().isEmpty);
    await settle(tester);
    expect(order, ['halt']);
    expect(await tester.runAsync(() => OfflineRepository(h.db).all()), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('«Scarica ora» offline shows a message; a double tap starts one run', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    var calls = 0;
    var online = false;
    final net = _Net(false)..onlineNow = () => online;
    await h.store.writeSettings(h.store.readSettings().copyWith(offlineAuto: true));
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: [
        ...roots(),
        networkProbeProvider.overrideWithValue(net),
        offlineDownloadNowProvider.overrideWithValue(() async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }),
      ],
    );
    await settle(tester);
    await tester.tap(find.text('Scarica ora'));
    await settle(tester);
    expect(find.text('Nessuna connessione: impossibile scaricare ora'), findsOneWidget);
    expect(calls, 0);
    online = true;
    await tester.tap(find.text('Scarica ora'));
    await tester.tap(find.text('Scarica ora'));
    await settle(tester);
    expect(calls, 1);
    await h.dispose(tester);
  });

  testWidgets('«Scarica ora» on mobile data asks first; unmetered goes straight (R-332)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    var calls = 0;
    Future<void> pumpWith(bool metered) => h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      extraOverrides: [
        ...roots(),
        networkProbeProvider.overrideWithValue(_Net(metered)),
        offlineDownloadNowProvider.overrideWithValue(() async => calls++),
      ],
    );
    await h.store.writeSettings(h.store.readSettings().copyWith(offlineAuto: true));
    await pumpWith(true);
    await settle(tester);
    await tester.tap(find.text('Scarica ora'));
    await settle(tester);
    expect(find.text('Stai usando dati mobili. Scaricare ora comunque?'), findsOneWidget);
    expect(calls, 0);
    await tester.tap(find.text('Scarica ora').last);
    await settle(tester);
    expect(calls, 1);
    await h.dispose(tester);
  });

  testWidgets('the section is hidden when off and empty (R-336)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: OfflineSection()), extraOverrides: roots());
    await settle(tester);
    expect(find.text('Offline'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the section shows N of M and used on cap (R-336)', (tester) async {
    phone(tester);
    final h = await Harness.create(tester);
    await seed(tester, h);
    await h.pump(tester, const Scaffold(body: OfflineSection()), extraOverrides: roots());
    await settle(tester);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('2 di 2 brani'), findsOneWidget);
    expect(find.textContaining('2,0 GB'), findsOneWidget);
    await h.dispose(tester);
  });
}
