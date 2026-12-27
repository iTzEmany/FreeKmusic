// Flipped by (fase 267)
// Station requests of the Radio section today, counted at the client (one call = one `stations/search`).
import 'dart:async';

import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/services/radio/radio_browser_client.dart';
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:codecore/services/radio/regions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

class _Client extends RadioBrowserClient {
  _Client() : super(Dio());

  int genre = 0, country = 0;

  /// While set, a country download waits for it.
  Completer<void>? gate;
  Completer<void> asked = Completer<void>();

  @override
  Future<List<RadioStation>> byCountry(String countryCode, {int limit = 3000}) async {
    country++;
    if (!asked.isCompleted) asked.complete();
    await gate?.future;
    return const [];
  }

  @override
  Future<({List<RadioStation> stations, int raw})> searchPage(
      {String? name, String? countryCode, String? tag, int limit = 50, int offset = 0}) async {
    genre++;
    return (stations: const <RadioStation>[], raw: 0);
  }
}

void main() {
  late _Client client;
  late RadioCatalog catalog;

  setUp(() {
    client = _Client();
    catalog = RadioCatalog(client, tempDir('radio_requests').path, now: () => DateTime(2026, 12, 26, 12));
  });

  test('a genre: one request with no copy, none with the copy in memory', () async {
    await catalog.byGenre('pop');
    expect(client.genre, 1);
    await catalog.byGenre('pop');
    expect(client.genre, 1);
  });

  test('the same genre asked twice at once with no copy: two requests', () async {
    await Future.wait([catalog.byGenre('pop'), catalog.byGenre('pop')]);
    expect(client.genre, 2);
  });

  // F-1868: «Vicino a me» and «Le più ascoltate» both ask for the country.
  // Flipped by F-1868 (fase 267): the request is shared (it was two).
  test('the country twice at once: one request with no copy, none with the copy', () async {
    Future<void> both() => Future.wait([
          catalog.country('IT'),
          catalog.country('IT', region: kItalianRegions.first),
        ]);
    client.gate = Completer<void>();
    final first = both();
    await client.asked.future;
    client.gate!.complete();
    await first;
    expect(client.country, 1);
    client.gate = null;
    await both();
    expect(client.country, 1);
  });
}
