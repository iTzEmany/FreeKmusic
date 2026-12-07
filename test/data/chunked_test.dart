import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/db/chunked.dart';

void main() {
  test('chunked splits 33 000 ids into 500-sized pieces without loss', () {
    final ids = List.generate(33000, (i) => i);
    final parts = chunked(ids);
    expect(parts.length, 66);
    expect(parts.every((c) => c.length <= 500), isTrue);
    expect(parts.expand((c) => c).toList(), ids);
    expect(chunked(<int>[]), isEmpty);
    expect(chunked([1, 2, 3], 2), [[1, 2], [3]]);
  });

  test('inChunks queries 33 000 ids against SQLite without the variable cap', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ids = List.generate(33000, (i) => i + 1);
    final rows = await inChunks<int, QueryRow>(
      ids,
      (c) => db.customSelect('SELECT id FROM tracks WHERE id IN (${List.filled(c.length, '?').join(',')})',
          variables: [for (final v in c) Variable<int>(v)]).get(),
    );
    expect(rows, isEmpty);
  });
}
