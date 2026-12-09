import 'package:codecore/data/db/app_database.dart' show ArtistCountry;
import 'package:codecore/data/repositories/artist_country_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/artist_country_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/settings_store_provider.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show shufflePlusMeteredProvider;
import 'package:codecore/providers/startup_providers.dart';
import 'package:codecore/providers/user_activity_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/wait_until.dart';

class _Repo implements ArtistCountryRepository {
  int asked = 0;

  @override
  Future<List<String>> libraryArtistNames() async {
    asked++;
    return const [];
  }

  @override
  Future<Map<String, ArtistCountry>> ofMany(Iterable<String> artistKeys) async => const {};

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Jam extends JamController {
  @override
  JamUiState build() => const JamUiState();
}

class _Scan extends ScanNotifier {
  @override
  ScanState build() => const ScanState();
  void scan() => state = const ScanState(running: true);
  void finish() => state = const ScanState();
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Repo repo;

  Future<ProviderContainer> start({bool enrichment = true, bool metered = false}) async {
    SharedPreferences.setMockInitialValues({
      if (!enrichment) ...{'autoEnrich': false, 'autoLyrics': false, 'autoCuriosities': false, 'creditsDetails': false},
    });
    repo = _Repo();
    final c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      artistCountryRepositoryProvider.overrideWithValue(repo),
      startupSettledProvider.overrideWith((_) async {}),
      shufflePlusMeteredProvider.overrideWithValue(() async => metered),
      userActivityProvider.overrideWithValue(UserActivity()),
      jamProvider.overrideWith(_Jam.new),
      scanStateProvider.overrideWith(_Scan.new),
    ]);
    addTearDown(c.dispose);
    c.read(artistCountryStartProvider);
    await waitUntil(() => repo.asked > 0 || metered || !enrichment, reason: 'the first round');
    await Future<void>.delayed(const Duration(milliseconds: 100)); // negative wait: lets a wrongly started round show
    return c;
  }

  test('with the enrichment on and the network free, it looks at the library once the app has settled', () async {
    await start();
    expect(repo.asked, 1);
  });

  test('a scan that ends starts another round', () async {
    final c = await start();
    (c.read(scanStateProvider.notifier) as _Scan)
      ..scan()
      ..finish();
    await waitUntil(() => repo.asked == 2, reason: 'the round after the scan');
    expect(repo.asked, 2);
  });

  test('with every enrichment off the web is never asked, not even after a scan', () async {
    final c = await start(enrichment: false);
    (c.read(scanStateProvider.notifier) as _Scan)
      ..scan()
      ..finish();
    await Future<void>.delayed(const Duration(milliseconds: 100)); // negative wait: no round may start
    expect(repo.asked, 0);
  });

  test('on a metered network nothing starts', () async {
    await start(metered: true);
    expect(repo.asked, 0);
  });
}
