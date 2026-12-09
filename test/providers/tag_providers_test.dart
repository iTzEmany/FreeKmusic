import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/tag_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/wait_until.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<int> track(String title) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$title.mp3',
        title: title,
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
      ));

  test('tagsProvider lists the tags with the number of tracks that carry them', () async {
    final repo = c.read(tagRepositoryProvider);
    final rock = await repo.create('rock');
    await repo.create('calm');
    await repo.assign([await track('a'), await track('b')], rock);
    c.listen(tagsProvider, (_, _) {}); // a provider nobody listens to is paused
    final tags = await c.read(tagsProvider.future);
    expect([for (final t in tags) (t.tag.name, t.trackCount)], [('calm', 0), ('rock', 2)]);
  });

  test('tagTracksProvider follows a tag as it is assigned and unassigned', () async {
    final repo = c.read(tagRepositoryProvider);
    final id = await repo.create('rock');
    final a = await track('a');
    final seen = <List<String>>[];
    c.listen(tagTracksProvider('rock'), (_, now) => seen.add([for (final t in now.value ?? const []) t.title]), fireImmediately: true);
    await repo.assign([a], id);
    await waitUntil(() => seen.any((l) => l.length == 1 && l.single == 'a'), reason: 'the tag shows the track');
    await repo.unassign([a], id);
    await waitUntil(() => seen.last.isEmpty, reason: 'the tag shows no track');
    expect(seen.any((l) => l.length == 1 && l.single == 'a'), isTrue);
    expect(seen.last, isEmpty);
  });
}
