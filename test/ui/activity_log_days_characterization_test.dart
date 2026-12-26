// «Oggi» and «Ieri» of the Registro, on a fake clock (stays through the refactor).
import 'package:codecore/core/clock.dart';
import 'package:codecore/data/settings/app_settings.dart' show AppSettings;
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/recognition_providers.dart';
import 'package:codecore/providers/settings_providers.dart' show SettingsNotifier, settingsProvider;
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings();
}

class _Log extends ActivityLogNotifier {
  _Log(this.entries);
  final List<LogEntry> entries;

  @override
  ActivityLogState build() => ActivityLogState(entries, entries.length);
  @override
  Future<void> prune() async {}
}

void main() {
  Future<void> check(WidgetTester tester, DateTime now) async {
    nowMsOverride = () => now.millisecondsSinceEpoch;
    addTearDown(() => nowMsOverride = null);
    LogEntry dl(int id, DateTime at) => LogEntry(
        id: id, at: at, item: ActivityItem(kind: ActivityKind.download, key: 'k$id', name: 'D$id', running: false));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        activityLogProvider.overrideWith(() => _Log([
              dl(1, now),
              dl(2, now.subtract(const Duration(minutes: 1))),
            ])),
        unfinishedImportsProvider.overrideWith((ref) => Stream.value(const [])),
        proposalsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: const MaterialApp(
        locale: Locale('it'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ActivityLogScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Oggi'), findsOneWidget);
    expect(find.text('Ieri'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Oggi')).dy, lessThan(tester.getTopLeft(find.text('Ieri')).dy));
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('at midnight a minute ago is «Ieri»', (tester) => check(tester, DateTime(2026, 12, 26)));

  testWidgets('at midnight of 1 January the 31 December is «Ieri»', (tester) => check(tester, DateTime(2027)));
}
