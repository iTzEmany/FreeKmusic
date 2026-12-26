import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long a converted family provider outlives its last listener.
const kFamilyCache = Duration(seconds: 30);

/// `retry:` of a provider behind a page that shows its error: 0.2 + 0.4 + 0.8 s,
/// not the ~30 s of skeleton of the default.
Duration? shortRetry(int count, Object error) =>
    ProviderContainer.defaultRetry(count, error, maxRetries: 3);

extension CacheFor on Ref {
  /// Keeps an autoDispose provider alive for [d] after its last listener goes,
  /// so a back-navigation shows the cached value instead of a loading flash.
  ///
  /// Trap: the timer starts only in `onCancel`, which fires after a listener was
  /// added and then removed. A provider only read with `ref.read(...future)` never
  /// gets a listener, so it stays alive forever: watch or listen to it instead.
  void cacheFor(Duration d) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(d, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
  }
}
