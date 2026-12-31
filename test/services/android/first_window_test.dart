import 'dart:async';
import 'dart:ui' show Size;

import 'package:codecore/services/android/first_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('waits for a window, then shows once', (tester) async {
    tester.view.physicalSize = Size.zero;
    addTearDown(tester.view.reset);
    var shown = 0;
    onFirstWindow(() => shown++);
    expect(shown, 0);
    tester.view.physicalSize = const Size(100, 100);
    tester.view.physicalSize = const Size(200, 200);
    expect(shown, 1);
    onFirstWindow(() => shown++);
    expect(shown, 2);
  });

  testWidgets('playback shows it without a window, once', (tester) async {
    tester.view.physicalSize = Size.zero;
    addTearDown(tester.view.reset);
    final playing = StreamController<bool>(sync: true);
    addTearDown(playing.close);
    var shown = 0;
    onFirstWindow(() => shown++, playing: playing.stream);
    playing.add(false);
    expect(shown, 0);
    playing.add(true);
    tester.view.physicalSize = const Size(100, 100);
    expect(shown, 1);
  });
}
