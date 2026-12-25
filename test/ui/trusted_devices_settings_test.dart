import 'package:codecore/data/db/tables.dart' show TombstoneKind;
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(500, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _Hub extends ShareHubNotifier {
  static final applied = <bool>[];
  static final settings = <Set<String>>[];

  @override
  ShareHubState build() => const ShareHubState();

  @override
  Future<SyncPlan> planPlaylistSync(TrustedDevice device) async => SyncPlan(
    const [],
    CollectionPlan(
      deletes: [
        TombstoneData(
          kind: TombstoneKind.favoriteAlbum,
          key: 'a|b',
          deletedAt: 5,
        ),
      ],
      settings: const [
        SettingChange('theme', 'dark', 'light'),
        SettingChange('autoLyrics', true, false),
      ],
    ),
  );

  @override
  Future<int> applyPlaylistSync(
    SyncPlan plan, {
    bool collections = false,
  }) async {
    applied.add(collections);
    return 0;
  }

  @override
  void applySettingsSync(SyncPlan plan, Set<String> keys) => settings.add(keys);
}

Future<void> _pairOne(
  WidgetTester tester,
  Harness h, {
  required bool mine,
}) async {
  final devices = TrustedDevices([
    TrustedDevice(
      id: 'pc',
      name: 'PC di Marco',
      fingerprint: 'a1f309bc77d24e10ffee0011',
      pairedAt: 1,
      mine: mine,
    ),
  ]);
  await tester.runAsync(() => h.store.writeTrustedDevicesRaw(devices.encode()));
  await h.pump(
    tester,
    const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
    extraOverrides: [shareHubProvider.overrideWith(_Hub.new)],
  );
  await tester.ensureVisible(find.text('PC di Marco'));
  await tester.tap(find.text('PC di Marco'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no paired device: the section is not shown', (tester) async {
    _tall(tester);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
    );
    expect(
      find.text('Rete locale'),
      findsNothing,
      reason: 'one group: no title',
    );
    expect(find.text('Dispositivi abbinati'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'a paired device: fingerprint, accept automatically, revoke with confirmation',
    (tester) async {
      _tall(tester);
      final h = await Harness.create(tester);
      final devices = TrustedDevices([
        const TrustedDevice(
          id: 'pc',
          name: 'PC di Marco',
          fingerprint: 'a1f309bc77d24e10ffee0011',
          pairedAt: 1700000000000,
        ),
      ]);
      await tester.runAsync(
        () => h.store.writeTrustedDevicesRaw(devices.encode()),
      );
      await h.pump(
        tester,
        const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
      );

      expect(find.text('Dispositivi abbinati'), findsOneWidget);
      expect(find.text('PC di Marco'), findsOneWidget);
      expect(find.text('Impronta A1F3-09BC-77D2-4E10'), findsOneWidget);

      await tester.ensureVisible(find.text('PC di Marco'));
      await tester.tap(find.text('PC di Marco'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Abbinato il'), findsOneWidget);
      await tester.tap(find.text('Accetta automaticamente'));
      await tester.pumpAndSettle();
      expect(
        TrustedDevices.decode(h.store.readTrustedDevicesRaw())
            .byId('pc')!
            .autoAccept,
        isTrue,
      );

      await tester.tap(find.text('Mio dispositivo'));
      await tester.pumpAndSettle();
      expect(
        TrustedDevices.decode(h.store.readTrustedDevicesRaw()).byId('pc')!.mine,
        isTrue,
      );

      await tester.ensureVisible(find.text('Revoca'));
      await tester.tap(find.text('Revoca'));
      await tester.pumpAndSettle();
      expect(find.text('Revocare «PC di Marco»?'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(
        find.text('PC di Marco'),
        findsOneWidget,
        reason: 'cancelling keeps the device',
      );

      await tester.tap(find.text('Revoca'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Revoca'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PC di Marco'), findsNothing);
      expect(find.text('Dispositivi abbinati'), findsNothing);
      expect(
        TrustedDevices.decode(h.store.readTrustedDevicesRaw()).isEmpty,
        isTrue,
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a device that is not mine: only «Sincronizza playlist», no «Sincronizza ora»',
    (tester) async {
      _tall(tester);
      final h = await Harness.create(tester);
      await _pairOne(tester, h, mine: false);
      expect(find.text('Sincronizza ora'), findsNothing);
      expect(find.text('Sincronizza playlist'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'own device: removals and settings are applied only after the confirm, only the ticked settings',
    (tester) async {
      _tall(tester);
      _Hub.applied.clear();
      _Hub.settings.clear();
      final h = await Harness.create(tester);
      await _pairOne(tester, h, mine: true);
      await tester.tap(find.text('Sincronizza ora'));
      await tester.pumpAndSettle();
      expect(_Hub.applied, isEmpty, reason: 'nothing before the confirm');
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(_Hub.applied, isEmpty);

      await tester.tap(find.text('Sincronizza ora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tema'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Applica e rimuovi 1 elemento'));
      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 500),
      ); // the snackbar, before it times out
      expect(_Hub.applied, [true]);
      expect(_Hub.settings, [
        {'theme'},
      ]);
      expect(
        find.text('Sincronizzato: 1 elemento'),
        findsNothing,
        reason: '1 removal + 1 setting = 2',
      );
      expect(find.text('Sincronizzati: 2 elementi'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'six devices with the same name are distinguishable; «Rimuovi i vecchi» keeps the latest',
    (tester) async {
      _tall(tester);
      final h = await Harness.create(tester);
      final devices = TrustedDevices([
        for (var i = 0; i < 6; i++)
          TrustedDevice(
            id: 'p$i',
            name: 'Pixel',
            fingerprint: '${i}1f309bc77d24e10ffee0011',
            pairedAt: 1700000000000 + i * 86400000 * 3,
          ),
      ]);
      await tester.runAsync(
        () => h.store.writeTrustedDevicesRaw(devices.encode()),
      );
      await h.pump(
        tester,
        const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
      );
      final subs = find.textContaining(', abbinato il');
      expect(subs, findsNWidgets(6));
      expect(
        {for (final e in subs.evaluate()) (e.widget as Text).data}.length,
        6,
        reason: 'all subtitles differ',
      );

      final tile = find.text('Rimuovi i vecchi «Pixel» (5)');
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(
        TrustedDevices.decode(h.store.readTrustedDevicesRaw()).all.length,
        6,
        reason: 'cancel keeps all',
      );

      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Rimuovi'),
        ),
      );
      await tester.pumpAndSettle();
      final left = TrustedDevices.decode(h.store.readTrustedDevicesRaw()).all;
      expect(left.map((d) => d.id), ['p5']);
      await h.dispose(tester);
    },
  );

  testWidgets(
    '«Rimuovi i vecchi»: names are grouped ignoring case, a device marked mine is never removed and the dialog says so',
    (tester) async {
      _tall(tester);
      final h = await Harness.create(tester);
      TrustedDevice d(String id, String name, int day, {bool mine = false}) => TrustedDevice(
        id: id,
        name: name,
        fingerprint: '${id}1f309bc77d24e10ffee0011',
        pairedAt: 1700000000000 + day * 86400000,
        mine: mine,
      );
      final devices = TrustedDevices([
        d('a1', 'mi a3', 1, mine: true),
        d('a2', 'Mi A3', 2),
        d('a3', 'MI A3', 3),
      ]);
      await tester.runAsync(() => h.store.writeTrustedDevicesRaw(devices.encode()));
      await h.pump(
        tester,
        const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av9)),
      );
      final tile = find.text('Rimuovi i vecchi «MI A3» (1)');
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 dispositivo segnato come «mio» resta'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Rimuovi')));
      await tester.pumpAndSettle();
      final left = TrustedDevices.decode(h.store.readTrustedDevicesRaw()).all;
      expect(left.map((d) => d.id).toSet(), {'a1', 'a3'});
      await h.dispose(tester);
    },
  );
}
