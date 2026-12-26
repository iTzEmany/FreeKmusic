import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shuffle_plus_providers.dart' show networkProbeProvider;

/// True while the system says there is no network (Android; elsewhere never).
final offlineProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final probe = ref.watch(networkProbeProvider);
  yield !(await probe.current()).online;
  await for (final _ in probe.changes) {
    yield !(await probe.current()).online;
  }
});
