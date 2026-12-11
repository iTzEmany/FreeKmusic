import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a family stream provider is disposed once its last listener goes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    final p = albumTracksProvider('k');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);
    // ignore: deprecated_member_use
    expect(c.exists(p), isTrue);
    sub.close();
    await Future<void>.delayed(Duration.zero);
    // ignore: deprecated_member_use
    expect(c.exists(p), isFalse);
  });
}
