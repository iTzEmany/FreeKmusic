// F-1714: a genre is read a page of 50 at a time.
import 'package:codecore/services/radio/radio_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';
import 'radio_browser_client_test.dart' show RadioAdapter, clientOver, radioJson;

/// A row of `stations/search`; an empty [url] is one the app cannot play.
Map<String, Object> row(int i, {String? url}) =>
    {'stationuuid': 's$i', 'name': 'Station $i', 'url': url ?? 'http://s/$i'};

void main() {
  late RadioAdapter adapter;
  late RadioCatalog catalog;
  late List<Object> rows;

  List<Map<String, String>> asked() => [
        for (final r in adapter.sent)
          if (r.uri.path.endsWith('stations/search')) r.uri.queryParameters,
      ];

  setUp(() {
    adapter = RadioAdapter({
      'all.api.radio-browser.info/json/servers': () => radioJson(const []),
      'de1.api.radio-browser.info/json/stations/search': () => radioJson(rows),
    });
    catalog = RadioCatalog(clientOver(adapter), tempDir('radio_paging').path, now: () => DateTime(2026, 12, 26, 12));
  });

  test('page 2 asks offset=50; each page is cached on its own', () async {
    rows = [for (var i = 0; i < 50; i++) row(i)];
    expect((await catalog.byGenre('rock')).last, isFalse);
    await catalog.byGenre('rock', offset: 50);
    await catalog.byGenre('rock', offset: 50);
    expect([for (final q in asked()) (q['tag'], q['offset'], q['limit'])], [('rock', '0', '50'), ('rock', '50', '50')]);
  });

  test('12 stations close the list', () async {
    rows = [for (var i = 0; i < 12; i++) row(i)];
    final page = await catalog.byGenre('rock');
    expect(page.stations, hasLength(12));
    expect(page.last, isTrue);
  });

  test('a full page with unplayable and repeated rows is not the last', () async {
    rows = [for (var i = 0; i < 48; i++) row(i), row(48, url: ''), row(0)];
    final page = await catalog.byGenre('rock');
    expect(page.stations, hasLength(48));
    expect(page.last, isFalse);
  });
}
