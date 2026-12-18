import 'dart:async';

import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/rules/rule_ast.dart' show RuleField;
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/smart_preview_providers.dart';
import 'package:codecore/ui/screens/smart/smart_filter_model.dart';
import 'package:codecore/ui/screens/smart/smart_preview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:codecore/ui/theme/app_theme.dart' show buildThemeFromColors;

Track _track(int id, String title, String artist) => Track(
  hiddenByFolder: false,
  excludeFromStats: false,
  saved: false,
  coverSource: 0,
  id: id,
  path: '/m/$id.mp3',
  title: title,
  artist: artist,
  albumKey: 'k',
  durationMs: 1000,
  format: 'mp3',
  sizeBytes: 1,
  mtimeMs: 1,
  hasCover: false,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: 0,
  addedAt: 0,
  playCount: 0,
);

final _jazz = FilterCard(FilterKind.text, field: RuleField.genre, text: 'jazz');
final _rock = FilterCard(FilterKind.text, field: RuleField.genre, text: 'rock');

void main() {
  Future<void> pump(WidgetTester tester, List<Override> overrides, {List<FilterCard> cards = const []}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SmartPreview(rules: 'genere:jazz OR genere:rock', sort: SmartSort.title, limit: null, cards: cards),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('smart-preview-toggle')));
    await tester.pump();
  }

  testWidgets('closed: nothing is computed; open: loading, then rows with the matching cards', (tester) async {
    final done = Completer<List<RulePreviewRow>>();
    var calls = 0;
    SmartPreviewKey? key;
    await pump(tester, [
      smartPreviewProvider.overrideWith((ref, k) {
        calls++;
        key = k;
        return done.future;
      }),
    ], cards: [_jazz, _rock]);
    expect(calls, 0);
    expect(find.text('Anteprima'), findsOneWidget);
    await open(tester);
    expect(calls, 1);
    expect(key!.cards, 'genere:jazz\ngenere:rock');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    done.complete([
      (track: _track(1, 'So What', 'Miles Davis'), cards: [0]),
      (track: _track(2, 'Both', 'X'), cards: [0, 1]),
    ]);
    await tester.pump();
    expect(find.text('So What'), findsOneWidget);
    expect(find.text('Genere: jazz'), findsNWidgets(2));
    expect(find.text('Genere: rock'), findsOneWidget);
    expect(find.bySemanticsLabel('Both, X, Corrisponde a: Genere: jazz, Genere: rock'), findsOneWidget);
  });

  testWidgets('without cards (Tutte, Avanzate, one card) there are no chips', (tester) async {
    await pump(tester, [
      smartPreviewProvider.overrideWith((ref, k) async => [(track: _track(1, 'So What', 'Miles'), cards: <int>[])]),
    ]);
    await open(tester);
    await tester.pump();
    expect(find.text('So What'), findsOneWidget);
    expect(find.textContaining('Corrisponde'), findsNothing);
  });

  testWidgets('empty state', (tester) async {
    await pump(tester, [smartPreviewProvider.overrideWith((ref, k) async => <RulePreviewRow>[])]);
    await open(tester);
    await tester.pump();
    expect(find.text('Nessun brano corrisponde alle regole.'), findsOneWidget);
  });

  testWidgets('error state', (tester) async {
    await pump(tester, [smartPreviewProvider.overrideWith((ref, k) async => throw StateError('x'))]);
    await open(tester);
    await tester.pump();
    expect(find.text('Anteprima non disponibile. Controlla le regole.'), findsOneWidget);
  });

  testWidgets('the toggle is at least 48dp high', (tester) async {
    await pump(tester, [smartPreviewProvider.overrideWith((ref, k) async => <RulePreviewRow>[])]);
    expect(tester.getSize(find.byKey(const Key('smart-preview-toggle'))).height, greaterThanOrEqualTo(48));
  });
}
