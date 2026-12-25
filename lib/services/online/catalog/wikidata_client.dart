import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../net/http_client.dart';

/// Wikidata: from an item to the title of its Wikipedia page, in each language.
class WikidataClient {
  WikidataClient(this._web);

  final WebClient _web;

  /// For each item in [ids], its page title per language of [langs] (`it` →
  /// «Pink Floyd»); items or languages without a page are absent. Strict: an
  /// unreachable service throws [WebUnavailableException].
  Future<Map<String, Map<String, String>>> sitelinks(
    List<String> ids,
    List<String> langs, {
    CancelToken? cancel,
  }) async {
    if (ids.isEmpty || langs.isEmpty) return const {};
    final data = await _web.getJson(
      'https://www.wikidata.org/w/api.php',
      query: {
        'action': 'wbgetentities',
        'ids': ids.join('|'),
        'props': 'sitelinks',
        'sitefilter': langs.map((l) => '${l}wiki').join('|'),
        'format': 'json',
      },
      cancel: cancel,
      strict: true,
    );
    final entities = data is Map ? data['entities'] : null;
    if (entities is! Map) return const {};
    final out = <String, Map<String, String>>{};
    for (final e in entities.entries) {
      final links = e.value is Map ? (e.value as Map)['sitelinks'] : null;
      if (links is! Map) continue;
      final byLang = <String, String>{};
      for (final l in langs) {
        final t = links['${l}wiki'];
        if (t is Map && t['title'] is String) byLang[l] = t['title'] as String;
      }
      if (byLang.isNotEmpty) out['${e.key}'] = byLang;
    }
    if (out.isEmpty) AppLog.i('wikidata: no pages for $ids');
    return out;
  }

  /// The ISO 3166-1 alpha-2 code of the country of item [id]: its citizenship (P27), else
  /// its country of origin (P495, bands), through the country's own code (P297). Null when
  /// the item has none. Strict: an unreachable service throws [WebUnavailableException].
  Future<String?> countryOf(String id, {CancelToken? cancel}) async {
    final own = (await _claims([id], cancel))[id];
    var countries = _items(own?['P27']);
    if (countries.isEmpty) countries = _items(own?['P495']);
    if (countries.isEmpty) return null;
    final claims = await _claims(countries, cancel);
    for (final c in countries) {
      final list = claims[c]?['P297'];
      final value = list is List && list.isNotEmpty
          ? _mainValue(list.first)
          : null;
      if (value is String && RegExp(r'^[A-Z]{2}$').hasMatch(value)) {
        return value;
      }
    }
    return null;
  }

  Future<Map<String, Map>> _claims(
    List<String> ids,
    CancelToken? cancel,
  ) async {
    final data = await _web.getJson(
      'https://www.wikidata.org/w/api.php',
      query: {
        'action': 'wbgetentities',
        'ids': ids.join('|'),
        'props': 'claims',
        'format': 'json',
      },
      cancel: cancel,
      strict: true,
    );
    final entities = data is Map ? data['entities'] : null;
    if (entities is! Map) return const {};
    return {
      for (final e in entities.entries)
        if (e.value is Map && (e.value as Map)['claims'] is Map)
          '${e.key}': (e.value as Map)['claims'] as Map,
    };
  }

  // shortcut: at most 3 countries are read (the first listed); upgrade if dual citizens come out wrong.
  static List<String> _items(Object? statements) => [
    if (statements is List)
      for (final s in statements)
        if (_mainValue(s) case {'id': final String id}) id,
  ].take(3).toList();

  static Object? _mainValue(Object? statement) {
    final snak = statement is Map ? statement['mainsnak'] : null;
    final data = snak is Map ? snak['datavalue'] : null;
    return data is Map ? data['value'] : null;
  }
}
