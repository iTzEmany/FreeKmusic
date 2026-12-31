// «Fonti dei generi» (273.6): missing, works, refused.
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/discogs_providers.dart';
import 'package:codecore/services/online/catalog/discogs_client.dart' show DiscogsCheck;
import 'package:codecore/providers/online_providers.dart' show discogsClientProvider, discogsKeyProvider;
import 'package:codecore/ui/screens/settings/genre_sources_screen.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/enrich_completer_providers.dart';
import 'package:codecore/providers/genre_recheck.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/online_providers.dart' show genreEnricherProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/services/online/enrich/genre_enricher.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_discogs.dart';

/// The real ops reach the database and the completer; the screen only needs the check and the store.
class _Ops implements DiscogsKeyOps {
  _Ops(this.ref);

  final Ref ref;

  @override
  Future<DiscogsCheck?> test(String typed) async {
    final store = ref.read(discogsKeyProvider);
    final token = typed.trim().isEmpty ? (await store.read())!.token : typed.trim();
    final result = await ref.read(discogsClientProvider).check(token);
    if (result != DiscogsCheck.refused || token == (await store.read())?.token) {
      await store.save(token, refused: result == DiscogsCheck.refused);
    }
    ref.invalidate(discogsKeyStateProvider);
    return result;
  }

  @override
  Future<void> remove() async {
    await ref.read(discogsKeyProvider).remove();
    ref.invalidate(discogsKeyStateProvider);
  }
}

class _Settings extends SettingsNotifier {
  _Settings(this.auto);

  final bool auto;

  @override
  AppSettings build() => AppSettings(autoEnrich: auto);
}

class _Completer extends EnrichCompleterNotifier {
  _Completer(this.initial);

  final EnrichCompleterState initial;
  int starts = 0;

  @override
  EnrichCompleterState build() => initial;

  @override
  Future<void> start() async => starts++;
}

class _NoJam extends JamController {
  @override
  JamUiState build() => const JamUiState();
}

class _Net extends NetworkProbe {
  _Net(this.kind) : super(android: false);

  final NetworkKind kind;

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<NetworkKind> current() async => kind;
}

class _Picks implements GenrePickRepository {
  int reasked = 0;

  @override
  Future<void> reaskAll() async => reasked++;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Enricher implements GenreEnricher {
  @override
  void forget() {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// What the recheck section reads, with songs still waiting for the search.
List<Override> _recheck({_Completer? completer, bool auto = true, NetworkKind net = const NetworkKind(), _Picks? picks}) => [
  genresPendingProvider.overrideWith((ref) => Stream.value(true)),
  settingsProvider.overrideWith(() => _Settings(auto)),
  enrichCompleterProvider.overrideWith(() => completer ?? _Completer(const EnrichCompleterState())),
  jamProvider.overrideWith(_NoJam.new),
  networkProbeProvider.overrideWithValue(_Net(net)),
  genrePickRepositoryProvider.overrideWithValue(picks ?? _Picks()),
  genreEnricherProvider.overrideWithValue(_Enricher()),
];

void main() {
  final l = l10nFor('it');

  Future<void> pump(WidgetTester t, List<Override> overrides) async {
    final (client, store) = fakeDiscogs(FakeDiscogsAdapter((_) => (200, {})), token: null);
    await t.pumpWidget(
      ProviderScope(
        overrides: [discogsKeyProvider.overrideWithValue(store), discogsClientProvider.overrideWithValue(client), ...overrides],
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GenreSourcesScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  bool enabled(WidgetTester t) => t.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed != null;

  testWidgets('«Ricontrolla i generi» drops the marks and starts the completer, key or not', (t) async {
    final completer = _Completer(const EnrichCompleterState()), picks = _Picks();
    await pump(t, _recheck(completer: completer, picks: picks));
    await t.tap(find.text(l.genreRecheck));
    await t.pumpAndSettle();
    expect((picks.reasked, completer.starts), (1, 1));
  });

  testWidgets('why the search is not running: automatic completion off, or no network', (t) async {
    await pump(t, _recheck(auto: false));
    expect(find.text(l.genreWaitOff), findsOneWidget);
    expect(enabled(t), isTrue);
    await t.pumpWidget(const SizedBox());
    await pump(t, _recheck(net: const NetworkKind(online: false)));
    expect(find.text(l.genreWaitOffline), findsOneWidget);
  });

  testWidgets('while the pass runs: the progress, and the button is off', (t) async {
    await pump(t, _recheck(completer: _Completer(const EnrichCompleterState(running: true, genres: (done: 2, total: 9)))));
    expect(find.text(l.genreProgress(2, 9)), findsOneWidget);
    expect(find.text(l.genreWaitOtherFirst), findsNothing);
    expect(enabled(t), isFalse);
  });

  testWidgets('missing, then works with a pasted key (trimmed), then refused, then removed', (t) async {
    var code = 200;
    final adapter = FakeDiscogsAdapter((_) => (code, {}));
    final (client, store) = fakeDiscogs(adapter, token: null);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          discogsKeyProvider.overrideWithValue(store),
          discogsClientProvider.overrideWithValue(client),
          discogsKeyOpsProvider.overrideWith(_Ops.new),
          ..._recheck(),
        ],
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GenreSourcesScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(l.discogsOpenPage), findsOneWidget);
    expect(find.text(l.dislikesRemove), findsNothing);
    expect(t.widget<TextField>(find.byType(TextField)).obscureText, isTrue);

    await t.enterText(find.byType(TextField), '  SecretToken123  ');
    await t.tap(find.text(l.discogsKeyTest));
    await t.pumpAndSettle();
    expect((await store.read())!.token, 'SecretToken123');
    expect(find.text(l.discogsKeyWorks), findsOneWidget);
    expect(find.textContaining('SecretToken123'), findsNothing);

    code = 401;
    await t.tap(find.text(l.discogsKeyTest));
    await t.pumpAndSettle();
    expect(find.text(l.discogsKeyRefused), findsOneWidget);
    expect(find.text(l.discogsKeyWorks), findsNothing);

    await t.tap(find.text(l.dislikesRemove));
    await t.pumpAndSettle();
    expect(await store.read(), isNull);
    expect(find.text(l.discogsKeyRefused), findsNothing);
  });

  testWidgets('a refused typed key: the refusal is shown, and that the saved one still works', (t) async {
    final (client, store) = fakeDiscogs(FakeDiscogsAdapter((_) => (401, {})), token: 'Good');
    await t.pumpWidget(
      ProviderScope(
        overrides: [discogsKeyProvider.overrideWithValue(store), discogsClientProvider.overrideWithValue(client), ..._recheck()],
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GenreSourcesScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Truncated');
    await t.tap(find.text(l.discogsKeyTest));
    // Not pumpAndSettle: the snackbar's countdown ring would run until it is gone.
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining(l.discogsKeyRefused), findsOneWidget);
    expect(find.textContaining('La chiave salvata resta e funziona.'), findsOneWidget);
    expect(find.text(l.discogsKeyWorks), findsOneWidget);
    expect((await store.read())!, (token: 'Good', refused: false));
  });

  testWidgets('a first key refused is told and not kept', (t) async {
    final (client, store) = fakeDiscogs(FakeDiscogsAdapter((_) => (401, {})), token: null);
    await t.pumpWidget(
      ProviderScope(
        overrides: [discogsKeyProvider.overrideWithValue(store), discogsClientProvider.overrideWithValue(client), ..._recheck()],
        child: MaterialApp(
          theme: buildThemeFromColors(CcColors.notte, false),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GenreSourcesScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Truncated');
    await t.tap(find.text(l.discogsKeyTest));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.discogsKeyRefused), findsOneWidget);
    expect(find.text(l.dislikesRemove), findsNothing);
    expect(await store.read(), isNull);
  });
}
