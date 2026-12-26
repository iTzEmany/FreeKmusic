// Fase 263 review: a source that fails but still holds a list (Album/Artisti).
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show LibraryFilter;
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _album = AlbumSummary(
  albumKey: 'a',
  title: 'A',
  artist: 'X',
  variousArtists: false,
  trackCount: 1,
  durationMs: 1,
  year: null,
  coverKey: null,
);

/// «Tutto» answers from [all]; the other filters fail.
class _Queries extends LibraryQueries {
  _Queries(super.db);

  final all = StreamController<List<AlbumSummary>>.broadcast();

  @override
  Stream<List<AlbumSummary>> watchAlbums({LibraryFilter filter = LibraryFilter.all}) =>
      filter == LibraryFilter.all ? all.stream : Stream.error(StateError('boom'));
}

void main() {
  late AppDatabase db;
  late _Queries queries;
  late ProviderContainer c;
  late List<String> log;
  final old = debugPrint;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    queries = _Queries(db);
    log = [];
    debugPrint = (m, {wrapWidth}) => log.add(m ?? '');
    c = ProviderContainer(retry: (_, _) => null, overrides: [libraryQueriesProvider.overrideWithValue(queries)]);
  });
  tearDown(() async {
    c.dispose();
    debugPrint = old;
    await queries.all.close();
    await db.close();
  });

  Iterable<String> failures() => log.where((l) => l.contains('boom'));

  ProviderSubscription<AsyncValue<List<LibraryEntry>>> watch(SortKey sort) =>
      c.listen(libraryEntriesProvider((ListScreen.albums, sort, true, true)), (_, _) {});

  test('the list of another filter is not shown: the error is', () async {
    final sub = watch(SortKey.title);
    await pumpEventQueue();
    queries.all.add([_album]);
    await pumpEventQueue();
    expect(sub.read().value, hasLength(1));
    c.read(libraryFilterProvider(ListScreen.albums).notifier).set(LibraryFilter.stream);
    await pumpEventQueue();
    expect(sub.read().hasError, isTrue);
  });

  test('a failed refresh keeps the list and is logged once', () async {
    final a = watch(SortKey.title);
    await pumpEventQueue();
    queries.all.add([_album]);
    await pumpEventQueue();
    queries.all.addError(StateError('boom'));
    await pumpEventQueue();
    expect(a.read().value, hasLength(1));
    expect(a.read().hasError, isFalse);
    final b = watch(SortKey.added);
    await pumpEventQueue();
    expect(b.read().value, hasLength(1));
    expect(failures(), hasLength(1));
  });
}
