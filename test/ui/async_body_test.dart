import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/widgets/async_body.dart';
import 'package:codecore/ui/widgets/error_state.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(AsyncValue<List<int>> v, {VoidCallback? onRetry, String? errorMessage}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('it'),
  home: Scaffold(
    body: AsyncBody<List<int>>(
      value: v,
      onRetry: onRetry,
      errorMessage: errorMessage,
      isEmpty: (d) => d.isEmpty,
      empty: const Text('vuoto'),
      data: (d) => Text('dati ${d.length}'),
    ),
  ),
);

void main() {
  testWidgets('loading shows the row skeleton after 150 ms, not a spinner', (tester) async {
    await tester.pumpWidget(_app(const AsyncLoading()));
    expect(find.byType(Skeleton), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Skeleton), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('data within 100 ms: the skeleton never shows', (tester) async {
    await tester.pumpWidget(_app(const AsyncLoading()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_app(const AsyncData([1])));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('dati 1'), findsOneWidget);
  });

  testWidgets('loading skeleton copes with unbounded and bounded height', (tester) async {
    Widget body() => AsyncBody<List<int>>(value: const AsyncLoading(), data: (_) => const SizedBox());
    Widget host(Widget child) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
    await tester.pumpWidget(host(ListView(children: [body()])));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(host(SizedBox(height: 100, child: body())));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('data and empty', (tester) async {
    await tester.pumpWidget(_app(const AsyncData([1, 2])));
    expect(find.text('dati 2'), findsOneWidget);
    await tester.pumpWidget(_app(const AsyncData([])));
    expect(find.text('vuoto'), findsOneWidget);
  });

  testWidgets('error shows the retry button and calls onRetry', (tester) async {
    var n = 0;
    await tester.pumpWidget(
      _app(AsyncError(Exception('boom'), StackTrace.empty), onRetry: () => n++),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FilledButton), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(n, 1);
  });

  testWidgets('error shows the custom errorMessage', (tester) async {
    await tester.pumpWidget(
      _app(AsyncError(Exception('boom'), StackTrace.empty), errorMessage: 'su misura'),
    );
    await tester.pumpAndSettle();
    expect(find.text('su misura'), findsOneWidget);
  });

  testWidgets('a failed reload after a dependency change shows the error, not the old data', (tester) async {
    final country = NotifierProvider<_Country, String>(_Country.new);
    final regions = FutureProvider<List<int>>((ref) async {
      if (ref.watch(country) == 'fr') throw Exception('offline');
      return [1];
    }, retry: (_, _) => null);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('it'),
        home: Scaffold(
          body: Consumer(builder: (_, ref, _) => AsyncBody<List<int>>(
            value: ref.watch(regions),
            data: (d) => Text('dati ${d.length}'),
          )),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('dati 1'), findsOneWidget);
    ProviderScope.containerOf(tester.element(find.byType(Scaffold))).read(country.notifier).set('fr');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('dati 1'), findsNothing);
    expect(find.byType(LoadError), findsOneWidget);
  });
}

class _Country extends Notifier<String> {
  @override
  String build() => 'it';
  void set(String v) => state = v;
}
