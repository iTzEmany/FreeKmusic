import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Polls [condition] every 10 ms in real time until it is true; throws [TestFailure] after [timeout].
Future<void> waitUntil(
  FutureOr<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 10),
  String reason = 'condition',
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) throw TestFailure('waitUntil timed out after $timeout: $reason');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Widget-test variant of [waitUntil]: lets real async work run, then pumps a frame, until [condition] holds.
/// [step] also advances the fake clock at each turn, for code waiting on a timer.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 10),
  String reason = 'condition',
  Duration? step,
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) throw TestFailure('waitUntil timed out after $timeout: $reason');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(step);
  }
}
