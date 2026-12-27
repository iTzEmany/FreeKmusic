// The line under each card of the settings index, one test per branch.
import 'package:codecore/core/online/yt_types.dart' show DownloadFormat;
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride;
import 'package:codecore/data/repositories/memory_queries.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/backup_providers.dart';
import 'package:codecore/providers/clock_provider.dart';
import 'package:codecore/providers/memory_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:codecore/ui/screens/settings/settings_summaries.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Log extends ActivityLogNotifier {
  _Log(this.toLookAt, [this.initial]);

  final int toLookAt;
  final ActivityLogState? initial;

  @override
  ActivityLogState build() => initial ?? ActivityLogState(
      const [], 0, null, [for (var i = 0; i < toLookAt; i++) LogEntry(id: i, at: DateTime(2026, 6, 15))]);
}

class _LastBackup extends AutoBackupLast {
  @override
  DateTime? build() => DateTime(2026, 3, 4);
}

final _now = DateTime(2026, 6, 15, 18);

/// Shows one summary; [watch] loads what the index only reads when it is already there.
Future<Harness> _show(
  WidgetTester t,
  String Function(BuildContext, WidgetRef) summary, {
  List<Override> overrides = const [],
  void Function(WidgetRef)? watch,
  Future<void> Function(Harness)? before,
}) async {
  final h = await Harness.create(t);
  if (before != null) await t.runAsync(() => before(h));
  await h.pump(
    t,
    Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          watch?.call(ref);
          return Text(summary(context, ref), key: const ValueKey('summary'));
        },
      ),
    ),
    extraOverrides: [clockProvider.overrideWithValue(() => _now), ...overrides],
  );
  await t.pumpAndSettle();
  return h;
}

String _text(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('summary'))).data!;

void _set(WidgetTester t, void Function(SettingsNotifier) write) =>
    write(ProviderScope.containerOf(t.element(find.byKey(const ValueKey('summary')))).read(settingsProvider.notifier));

void main() {
  final size = memoryTotalsProvider.overrideWith((ref) => Stream.value(const SizeTotals(sizeBytes: 3 * 1024 * 1024)));

  testWidgets('memory: the size when it is already measured', (t) async {
    final h = await _show(t, memorySummary, overrides: [size], watch: (ref) => ref.watch(memoryTotalsProvider));
    expect(_text(t), allOf(startsWith('3'), endsWith('di musica')));
    await h.dispose(t);
  });

  testWidgets('memory: the index does not start the count', (t) async {
    final h = await _show(t, memorySummary, overrides: [size]);
    expect(_text(t), 'Spazio occupato dalla musica');
    await h.dispose(t);
  });

  for (final (n, expected) in [(0, 'Tutto a posto'), (3, '3 da guardare')]) {
    testWidgets('log: $expected', (t) async {
      final h = await _show(
        t,
        logSummary,
        overrides: [activityLogProvider.overrideWith(() => _Log(n))],
        watch: (ref) => ref.watch(activityLogProvider),
      );
      expect(_text(t), expected);
      await h.dispose(t);
    });
  }

  for (final (name, state) in [
    ('loading', const ActivityLogState.loading()),
    ('after a failed read', const ActivityLogState.loading().copyWith(loaded: true, error: StateError('x'))),
  ]) {
    testWidgets('log: no «Tutto a posto» while $name', (t) async {
      final h = await _show(
        t,
        logSummary,
        overrides: [activityLogProvider.overrideWith(() => _Log(0, state))],
        watch: (ref) => ref.watch(activityLogProvider),
      );
      expect(_text(t), isNot('Tutto a posto'));
      await h.dispose(t);
    });
  }

  String Function(BuildContext, WidgetRef) of(SettingsPage p) => (c, ref) => settingsSummary(c, ref, p);

  testWidgets('network: the paired devices counted, and the mobile data on', (t) async {
    debugIsAndroidOverride = true;
    addTearDown(() => debugIsAndroidOverride = null);
    final devices = TrustedDevices([
      const TrustedDevice(id: 'pc', name: 'PC', fingerprint: 'a1f309bc77d24e10ffee0011', pairedAt: 1),
    ]);
    final h = await _show(
      t,
      of(SettingsPage.network),
      before: (h) => h.store.writeTrustedDevicesRaw(devices.encode()),
    );
    _set(t, (n) => n.update((s) => s.copyWith(mobileData: true)));
    await t.pumpAndSettle();
    expect(_text(t), 'Dati mobili accesi, 1 dispositivo');
    await h.dispose(t);
  });

  testWidgets('network on a computer with no paired device: the device name', (t) async {
    debugIsAndroidOverride = false;
    addTearDown(() => debugIsAndroidOverride = null);
    final h = await _show(t, of(SettingsPage.network));
    _set(t, (n) => n.update((s) => s.copyWith(deviceName: 'Studio')));
    await t.pumpAndSettle();
    expect(_text(t), 'Studio');
    await h.dispose(t);
  });

  testWidgets('backup: the date of the last one', (t) async {
    final h = await _show(t, of(SettingsPage.backup), overrides: [backupLastAtProvider.overrideWith(_LastBackup.new)]);
    expect(_text(t), 'Ultimo backup: 4 mar 2026');
    await h.dispose(t);
  });

  testWidgets('appearance: the text size', (t) async {
    final h = await _show(t, of(SettingsPage.appearance));
    _set(t, (n) => n.update((s) => s.copyWith(fontScale: 1.15)));
    await t.pumpAndSettle();
    expect(_text(t), endsWith('Testo grande'));
    await h.dispose(t);
  });

  testWidgets('online: the download choice and the chart country', (t) async {
    final h = await _show(t, of(SettingsPage.online));
    _set(t, (n) => n.update((s) => s.copyWith(chartCountry: 'DE', downloadFormat: DownloadFormat.original)));
    await t.pumpAndSettle();
    expect(_text(t), 'Download: Originale, Germania');
    await h.dispose(t);
  });
}
