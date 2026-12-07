/// Splits [list] into consecutive pieces of at most [size] (SQLite caps bound variables).
List<List<T>> chunked<T>(List<T> list, [int size = 500]) => [
  for (var i = 0; i < list.length; i += size) list.sublist(i, i + size > list.length ? list.length : i + size),
];

/// Runs [query] once per chunk of [ids] and concatenates the results.
Future<List<R>> inChunks<T, R>(Iterable<T> ids, Future<List<R>> Function(List<T> chunk) query, [int size = 500]) async {
  final out = <R>[];
  for (final c in chunked(ids.toList(), size)) {
    out.addAll(await query(c));
  }
  return out;
}
