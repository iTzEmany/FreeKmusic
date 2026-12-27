import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/player_streams.dart' show onlineEntriesProvider;
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/ui/screens/now_playing/suggested_info.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Track implements Track {
  _Track(this.id);
  @override
  final int id;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _yt = YtResult(id: 'v1', title: 'Oroscopo', channel: 'ch', duration: null, artists: ['Calcutta']);

void main() {
  Future<void> open(WidgetTester tester, {required bool suggested}) async {
    final entries = OnlineEntries();
    final id = entries.register(_yt, seedTitle: 'Nella stanza 2', suggested: suggested);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [onlineEntriesProvider.overrideWithValue(entries)],
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SuggestedInfo(track: _Track(id.value))),
        ),
      ),
    );
  }

  // Changed by 270.14: the tiles are gone (the mark sits by the heart, the rest is in the ⋮).
  testWidgets('a suggested song says why, with no tiles', (tester) async {
    await open(tester, suggested: true);
    expect(find.text('Suggerito: simile a «Nella stanza 2»'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('an online song that is not suggested shows nothing', (tester) async {
    await open(tester, suggested: false);
    expect(find.byType(Text), findsNothing);
  });
}
