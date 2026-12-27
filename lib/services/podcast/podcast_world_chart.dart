import '../../core/app_log.dart';
import '../../core/podcast/podcast_models.dart';
import '../online/catalog/catalog_cache.dart';
import 'apple_podcasts.dart';

/// The stores «Nel mondo» is made of (F-1708): fixed, all among `kChartCountries`.
const kWorldChartCountries = ['US', 'GB', 'CA', 'AU', 'DE', 'FR', 'ES', 'IT', 'BR', 'MX'];

/// Shows asked of each store.
const _perCountry = 25;

/// The merged chart over the countries read so far.
class WorldChart {
  const WorldChart({required this.entries, required this.countries, required this.done, this.oldest});

  final List<PodcastChartEntry> entries;

  /// Countries of [kWorldChartCountries] in [entries].
  final int countries;

  /// Nothing more is coming.
  final bool done;

  /// Date of the oldest copy used.
  final DateTime? oldest;
}

typedef _Page = ({List<(int position, PodcastChartEntry entry)> rows, DateTime storedAt});

/// The chart «Nel mondo»: one page per country kept on disk for [CatalogKind.podcastChart], at most one
/// request per country without a fresh copy.
class PodcastWorldChart {
  PodcastWorldChart({required this.apple, required this.cache, required DateTime Function() now})
      : _now = now; // ignore: prefer_initializing_formals

  final ApplePodcasts apple;
  final CatalogCache cache;
  final DateTime Function() _now;

  /// The request under way for a country, shared by every listener.
  final _inFlight = <String, Future<_Page>>{};

  /// The copies on disk first (expired ones too), then one emission after each country asked. A paused or
  /// cancelled listener stops at the next emission, so no new request starts; the answered ones are in the
  /// cache, on disk within its write delay. Throws a [PodcastException] when no country has any data.
  Stream<WorldChart> load() async* {
    final pages = <String, _Page>{};
    final copies = <String, _Page>{};
    final ask = <String>[];
    for (final country in kWorldChartCountries) {
      final stored = await cache.get(CatalogKind.podcastChart, country);
      final page = stored == null ? null : _decode(stored);
      if (page != null && !stored!.expired) {
        pages[country] = page;
      } else {
        if (page != null) copies[country] = page;
        ask.add(country);
      }
    }
    if (ask.isEmpty) {
      yield _merge(pages, done: true);
      return;
    }
    // An expired copy stands in until its country answers; it does not count as collected.
    WorldChart partial({required bool done}) => _merge({...copies, ...pages}, collected: pages.length, done: done);
    if (pages.isNotEmpty || copies.isNotEmpty) yield partial(done: false);
    var kind = PodcastErrorKind.network;
    for (var i = 0; i < ask.length; i++) {
      final country = ask[i], last = i == ask.length - 1;
      try {
        pages[country] = await (_inFlight[country] ??= _fetch(country).whenComplete(() {
          _inFlight.remove(country); // a block: returning the removed future would wait on itself
        }));
      } on PodcastException catch (e) {
        AppLog.w('world podcast chart: $country did not answer', e);
        kind = e.kind;
        if (copies[country] case final old?) pages[country] = old;
      }
      if (last && pages.isEmpty) throw PodcastException(kind, 'world chart');
      yield partial(done: last);
    }
  }

  Future<_Page> _fetch(String country) async {
    final entries = await apple.chart(country: country.toLowerCase(), limit: _perCountry);
    await cache.put(CatalogKind.podcastChart, country, [
      for (final (i, e) in entries.indexed)
        {'position': i + 1, 'appleId': e.appleId, 'name': e.name, 'author': e.author, 'artworkUrl': e.artworkUrl},
    ]);
    return (rows: [for (final (i, e) in entries.indexed) (i + 1, e)], storedAt: _now());
  }

  /// A stored page; null when nothing in it can be read.
  static _Page? _decode(CatalogEntry stored) {
    final json = stored.json;
    if (json is! List) return null;
    final rows = <(int, PodcastChartEntry)>[];
    for (final e in json) {
      if (e is! Map) continue;
      final position = e['position'], id = e['appleId'], name = e['name'], author = e['author'], art = e['artworkUrl'];
      if (position is! int || position < 1 || position > _perCountry || id is! String || name is! String) continue;
      rows.add((
        position,
        PodcastChartEntry(
          appleId: id,
          name: name,
          author: author is String ? author : null,
          artworkUrl: art is String ? art : null,
        ),
      ));
    }
    return rows.isEmpty ? null : (rows: rows, storedAt: stored.storedAt);
  }

  /// One row per show: points are the sum of (26 − position) over the countries; then the best position, then the name.
  WorldChart _merge(Map<String, _Page> pages, {required bool done, int? collected}) {
    final shows = <String, ({int points, int best, String country, PodcastChartEntry entry})>{};
    DateTime? oldest;
    // In the fixed order, not the order of arrival: the same pages give the same list.
    for (final country in kWorldChartCountries) {
      final page = pages[country];
      if (page == null) continue;
      if (oldest == null || page.storedAt.isBefore(oldest)) oldest = page.storedAt;
      final seen = <String>{};
      for (final (position, entry) in page.rows) {
        if (!seen.add(entry.appleId)) continue;
        final old = shows[entry.appleId];
        final better = old == null || position < old.best;
        shows[entry.appleId] = (
          points: (old?.points ?? 0) + _perCountry + 1 - position,
          best: better ? position : old.best,
          country: better ? country : old.country,
          entry: better ? entry : old.entry,
        );
      }
    }
    final sorted = shows.values.toList()
      ..sort((a, b) {
        if (a.points != b.points) return b.points - a.points;
        if (a.best != b.best) return a.best - b.best;
        return a.entry.name.toLowerCase().compareTo(b.entry.name.toLowerCase());
      });
    for (final s in sorted) {
      apple.rememberCountry(s.entry.appleId, s.country.toLowerCase());
    }
    return WorldChart(entries: [for (final s in sorted) s.entry], countries: collected ?? pages.length, done: done, oldest: oldest);
  }
}
