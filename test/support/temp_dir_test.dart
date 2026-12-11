import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'temp_dir.dart';

void main() {
  late Directory dir;
  late List<String> events;

  group('tempDir + track', () {
    setUp(() => events = []);

    test('body: open file and subscription', () async {
      dir = tempDir();
      final raf = track(File('${dir.path}/a.txt').openSync(mode: FileMode.write));
      raf.writeStringSync('x');
      final c = StreamController<int>();
      track(c.stream.listen((_) {}, onDone: () => events.add('done')));
      track(c);
      expect(dir.existsSync(), isTrue);
    });

    test('the previous test dir is gone and nothing stayed open', () {
      expect(dir.existsSync(), isFalse);
    });
  });

  test('closeTracked closes newest first and is idempotent', () async {
    final order = <int>[];
    track(_Closable(() => order.add(1)));
    track(_Closable(() => order.add(2)));
    await closeTracked();
    await closeTracked();
    expect(order, [2, 1]);
  });
}

class _Closable {
  _Closable(this.onClose);
  final void Function() onClose;
  Future<void> close() async => onClose();
}
