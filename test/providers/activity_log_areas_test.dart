import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

const _areas = {
  'scan': LogArea.songs,
  'enrich': LogArea.songs,
  'download': LogArea.songs,
  'transfer': LogArea.songs,
  'import': LogArea.songs,
  'correction': LogArea.songs,
  'cleanup': LogArea.songs,
  'secondOpinion': LogArea.songs,
  'enrichBackground': LogArea.songs,
  'genreReread': LogArea.songs,
  'artistCountries': LogArea.songs,
  'playbackFailed': LogArea.songs,
  'vanished': LogArea.songs,
  'measure': LogArea.songs,
  'releases': LogArea.online,
  'podcastRefresh': LogArea.online,
  'radio': LogArea.online,
  'offline': LogArea.online,
  'ytDlp': LogArea.system,
  'backup': LogArea.system,
};

LogEntry _row(String kind) =>
    LogEntry.fromRow(ActivityLogRow(id: 1, at: 0, kind: kind, name: 'n', done: 0, total: 0, failed: 0));

void main() {
  test('every kind written today has its area and icon; an unknown one is Sistema', () {
    expect(_areas.keys.toSet(), {...ActivityKind.values.map((k) => k.name), 'correction'});
    for (final MapEntry(:key, :value) in _areas.entries) {
      expect(areaOfKind(key), value, reason: key);
      expect(_row(key).area, value, reason: key);
      expect(_row(key).unknownKind, isFalse, reason: key);
      expect(logKindIcon(key), isNot(logKindIcon('fromTheFuture')), reason: key);
    }
    final unknown = _row('fromTheFuture');
    expect((unknown.area, unknown.unknownKind), (LogArea.system, true));
  });
}
