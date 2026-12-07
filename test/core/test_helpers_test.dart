import 'dart:io';

import 'package:codecore/core/pending_writes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';
import '../support/wait_until.dart';

void main() {
  test('waitUntil returns when the condition turns true', () async {
    var n = 0;
    await waitUntil(() => ++n > 3);
    expect(n, 4);
  });

  test('waitUntil times out with a TestFailure naming the reason', () async {
    await expectLater(
      waitUntil(() => false, timeout: const Duration(milliseconds: 50), reason: 'never'),
      throwsA(isA<TestFailure>().having((e) => e.message, 'message', contains('never'))),
    );
  });

  testWidgets('pumpUntil returns when the condition turns true', (tester) async {
    var n = 0;
    await pumpUntil(tester, () => ++n > 3);
    expect(n, 4);
  });

  late Directory created;
  test('tempDir creates a dir', () {
    created = tempDir();
    File('${created.path}/a.txt').writeAsStringSync('x');
    PendingWrites.track(Future<void>.delayed(const Duration(milliseconds: 50)));
  });
  test('tempDir removed after the previous test', () {
    expect(created.existsSync(), isFalse);
  });
}
