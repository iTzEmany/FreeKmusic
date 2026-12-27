import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/activity_log_repository.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _day = 86400000;
final _now = DateTime(2026, 11, 20, 12).millisecondsSinceEpoch;

class _Broken extends ActivityLogRepository {
  _Broken(super.db);
  bool failRefresh = false;
  @override
  Future<int> prune(int nowMs) => Future.error(StateError('prune'));
  @override
  Future<List<ActivityLogRow>> newerThan(int id) => failRefresh ? Future.error(StateError('db')) : super.newerThan(id);
}

void main() {
  late AppDatabase db;
  late ActivityLogRepository repo;
  setUp(() {
    nowMsOverride = () => _now;
    db = AppDatabase(NativeDatabase.memory());
    repo = ActivityLogRepository(db);
  });
  tearDown(() async {
    nowMsOverride = null;
    await db.close();
  });

  Future<int> add(String kind, {int ago = 0, bool failed = false, String? detail}) =>
      repo.add(at: _now - ago * _day, kind: kind, name: kind, failed: failed, detail: detail);

  Future<ProviderContainer> open() async {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      activityProvider.overrideWithValue(const ActivityState([], [])),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  test('the last 7 days, not retried, never repeated in the days; a retry takes a line out', () async {
    final today = await add('download', failed: true);
    final six = await add('scan', ago: 6, detail: '{"stopped":true}');
    final old = await add('download', ago: 8, failed: true);
    final retried = await add('download', ago: 1, failed: true, detail: '{"retried":true}');
    await add('import', failed: true, detail: '{"progress":true}');
    await add('download');
    final c = await open();

    var s = c.read(activityLogProvider);
    expect(s.attention.map((e) => e.id), [today, six]);
    expect(s.attentionCount, 2);
    final sections = groupLogSections(s.entries, LogArea.all, s.attention);
    final inDays = [for (final d in sections.days) for (final r in d.rows) ...[r.entry, ...r.group].map((e) => e.id)];
    expect(sections.attention.map((r) => r.entry.id), [today, six]);
    expect(inDays, containsAll([old, retried]));
    expect(inDays, isNot(anyOf(contains(today), contains(six))));
    expect(groupLogSections(s.entries, LogArea.online, s.attention).attention, isEmpty);

    await repo.setDetail(today, '{"retried":true}');
    await pumpEventQueue();
    s = c.read(activityLogProvider);
    expect(s.attention.map((e) => e.id), [six]);
  });

  test('a line exactly 7 days old is in, 1 ms older is out', () async {
    final edge = await add('download', ago: 7, failed: true);
    await repo.add(at: _now - 7 * _day - 1, kind: 'download', name: 'x', failed: true);
    final c = await open();
    expect(c.read(activityLogProvider).attention.map((e) => e.id), [edge]);
  });

  test('opening the Registro again drops what aged out of «Da guardare»', () async {
    await add('download', failed: true);
    final c = await open();
    expect(c.read(activityLogProvider).attentionCount, 1);
    nowMsOverride = () => _now + 8 * _day;
    await c.read(activityLogProvider.notifier).prune(); // what the screen does when it opens
    expect(c.read(activityLogProvider).attentionCount, 0);
  });

  test('a progress line is running', () {
    final e = LogEntry(at: DateTime(2026), detail: const {'progress': true});
    expect(outcomeOf(e), LogOutcome.running);
  });

  test('a failed prune still reads; a failed refresh is shown', () async {
    await add('download');
    final broken = _Broken(db);
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      activityLogRepositoryProvider.overrideWithValue(broken),
      activityProvider.overrideWithValue(const ActivityState([], [])),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(activityLogProvider).entries, hasLength(1));
    broken.failRefresh = true;
    await add('scan');
    await pumpEventQueue();
    expect(c.read(activityLogProvider).error, isNotNull);
    broken.failRefresh = false;
    await c.read(activityLogProvider.notifier).prune();
    expect((c.read(activityLogProvider).error, c.read(activityLogProvider).entries.length), (null, 2));
  });

  test('the query and outcomeOf agree', () async {
    final rows = <(String, bool, String?, LogOutcome)>[
      ('download', true, null, LogOutcome.failed),
      ('download', false, null, LogOutcome.done),
      ('radio', true, null, LogOutcome.warning),
      ('correction', true, '{"file":"readOnly"}', LogOutcome.warning),
      ('enrich', false, '{"notFound":2}', LogOutcome.warning),
      ('enrich', false, '{"notFound":0}', LogOutcome.done),
      ('enrichBackground', true, '{"noAnswer":true}', LogOutcome.stopped),
      ('genreReread', false, '{"stopped":true}', LogOutcome.stopped),
      ('import', true, '{"event":"rateLimited"}', LogOutcome.stopped),
      ('import', true, '{"event":"network"}', LogOutcome.failed),
      ('import', false, '{"event":"planned"}', LogOutcome.done),
      ('scan', false, '{broken', LogOutcome.done),
      ('fromTheFuture', true, '{"newField":{"a":1}}', LogOutcome.failed),
    ];
    final ids = <int, LogOutcome>{};
    for (final (kind, failed, detail, outcome) in rows) {
      ids[await add(kind, failed: failed, detail: detail)] = outcome;
    }
    final all = [for (final r in await repo.page(limit: 50)) LogEntry.fromRow(r)];
    expect({for (final e in all) e.id!: outcomeOf(e)}, ids);
    expect(
      (await repo.attention(sinceMs: 0)).map((r) => r.id).toSet(),
      {for (final e in ids.entries) if (e.value != LogOutcome.done) e.key},
    );
  });
}
