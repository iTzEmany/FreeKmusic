import 'dart:async';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/library/track_matcher.dart' show LibraryIndex;
import 'package:codecore/providers/clock_provider.dart';
import 'package:codecore/providers/external_share_provider.dart';
import 'package:codecore/providers/library_providers.dart' show libraryIndexProvider;
import 'package:codecore/providers/nav_providers.dart' show searchHasMusicProvider;
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/services/radio/radio_aired.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/ui/screens/now_playing/radio_panels.dart' show airedNowProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../services/radio/radio_browser_client_test.dart' show RadioAdapter, clientOver, radioJson;
import 'app_harness.dart';
import 'fake_share.dart';
import 'fake_youtube.dart';
import 'fake_ytm.dart';

const kOnda = RadioStation(
  id: 'onda',
  name: 'Radio Onda',
  streamUrl: 'http://radio.test/onda',
  homepage: 'http://onda.test',
  codec: 'AAC',
  bitrate: 128,
  countryCode: 'IT',
  tags: ['pop'],
);
const kFaro = RadioStation(id: 'faro', name: 'Faro FM', streamUrl: 'http://radio.test/faro', tags: ['pop'], countryCode: 'IT');

/// The clock of «Appena passati» in tests.
final kRadioNow = DateTime(2026, 12, 27, 21, 20);

/// Song searches answer [songs] (the plain search nothing), after [gate]; [offline] makes them fail.
class RadioYoutube extends FakeYoutube {
  List<YtResult> songs = [ytmSong('m1', 'Radio Ga Ga', artist: 'Queen', seconds: 340)];
  Completer<void>? gate;
  bool offline = false;

  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async {
    calls.add('music:$query');
    await gate?.future;
    if (offline) throw const YtException(YtErrorKind.network, 'offline');
    return songs;
  }

  @override
  Future<List<YtResult>> search(String query) async {
    calls.add('youtube:$query');
    return const [];
  }
}

class RadioFixture {
  RadioFixture._(this.h, this.youtube, this.adapter, this.store, this.share, this.overrides);

  final Harness h;
  final RadioYoutube youtube;

  /// Radio Browser: every request made.
  final RadioAdapter adapter;
  final RadioAiredStore store;
  final FakeShare share;
  final List<Override> overrides;

  /// The clock of the handler and of the screens (the new-attempt countdown).
  late DateTime Function(Duration) advance;

  int get similarRequests => adapter.sent.where((r) => r.uri.path.endsWith('stations/search')).length;

  /// [dir] holds the aired songs and the radio cache. The stations are not playing yet.
  static Future<RadioFixture> create(WidgetTester t, String dir, {bool music = true}) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    var clock = kRadioNow;
    final h = await Harness.create(t, radio: true, streamDefault: true, clock: () => clock);
    final youtube = RadioYoutube();
    final adapter = RadioAdapter({
      'all.api.radio-browser.info/json/servers': () => radioJson(const []),
      'de1.api.radio-browser.info/json/stations/search': () => radioJson([
        {'stationuuid': 'onda', 'name': 'Radio Onda', 'url': 'http://radio.test/onda', 'countrycode': 'IT', 'tags': 'pop'},
        {'stationuuid': 'citta', 'name': 'Città 88', 'url': 'http://radio.test/citta', 'countrycode': 'IT', 'tags': 'pop'},
      ]),
    });
    final store = RadioAiredStore(() async => '$dir/aired.json', now: () => kRadioNow);
    final share = FakeShare();
    final catalog = RadioCatalog(clientOver(adapter), dir, now: () => kRadioNow);
    final f = RadioFixture._(h, youtube, adapter, store, share, [
      clockProvider.overrideWithValue(() => clock),
      youtubeServiceProvider.overrideWithValue(youtube),
      libraryIndexProvider.overrideWith((ref) async => LibraryIndex(const [])),
      radioCatalogProvider.overrideWith((ref) async => catalog),
      radioAiredStoreProvider.overrideWithValue(store),
      airedNowProvider.overrideWithValue(() => kRadioNow),
      externalShareProvider.overrideWithValue(share),
      searchHasMusicProvider.overrideWithValue(music),
    ]);
    f.advance = (d) => clock = clock.add(d);
    return f;
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      // The database and the aired file answer in real time.
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester t,
    Widget screen, {
    String? onAir,
    Size size = const Size(411, 850),
    double textScale = 1,
    List<RadioStation> stations = const [kOnda, kFaro],
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() => h.handler.playStations(stations, 0));
    await h.pump(t, screen, extraOverrides: overrides, textScale: textScale);
    if (onAir != null) h.backend.titleC.add(onAir);
    await settle(t);
  }
}
