// F-1868: «Vicino a me» and «Le più ascoltate» ask for the same country together.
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

  int calls = 0;
  bool offline = false;
  Completer<void> asked = Completer<void>();
  Completer<void> gate = Completer<void>();

  @override
  Future<List<RadioStation>> byCountry(String countryCode, {int limit = 3000}) async {
    calls++;
    if (!asked.isCompleted) asked.complete();
    await gate.future;
    if (offline) throw const RadioOffline();
    return const [
      RadioStation(id: 'a', name: 'Milano', streamUrl: 'http://s/a', state: 'Lombardia'),
      RadioStation(id: 'b', name: 'Torino', streamUrl: 'http://s/b', state: 'Piemonte'),
    ];
  }
}

void main() {
  late _Client client;
  late RadioCatalog catalog;
  final region = kItalianRegions.firstWhere((r) => r.id == 'lombardia');

  setUp(() {
    client = _Client();
    catalog = RadioCatalog(client, tempDir('radio_sharing').path, now: () => DateTime(2026, 12, 26, 12));
  });

  /// Both callers at once, the download held until it has been asked for.
  Future<List<RadioList>> both() async {
    final all = Future.wait([catalog.country('IT'), catalog.country('it', region: region)]);
    await client.asked.future;
    client.gate.complete();
    return all;
  }

  test('twice at once with no copy: one request, each caller its own filter', () async {
    final r = await both();
    expect(client.calls, 1);
    expect(r[0].stations.map((s) => s.id), ['a', 'b']);
    expect(r[1].stations.map((s) => s.id), ['a']);
  });

  test('twice at once with a valid copy: no request', () async {
    client.gate.complete();
    await catalog.country('IT');
    client.calls = 0;
    await Future.wait([catalog.country('IT'), catalog.country('IT', region: region)]);
    expect(client.calls, 0);
  });

  test('a shared request that fails reaches both and is not kept', () async {
    client.offline = true;
    final errors = <Object>[];
    final first = catalog.country('IT').then<void>((_) {}, onError: errors.add);
    final second = catalog.country('IT', region: region).then<void>((_) {}, onError: errors.add);
    await client.asked.future;
    client.gate.complete();
    await Future.wait([first, second]);
    expect(errors, [isA<RadioOffline>(), isA<RadioOffline>()]);
    expect(client.calls, 1);
    client.offline = false;
    expect((await catalog.country('IT')).stations, hasLength(2));
    expect(client.calls, 2);
  });
}
