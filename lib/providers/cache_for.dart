import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long a converted family provider outlives its last listener.
const kFamilyCache = Duration(seconds: 30);

extension CacheFor on Ref {
  /// Keeps an autoDispose provider alive for [d] after its last listener goes,
  /// so a back-navigation shows the cached value instead of a loading flash.
  void cacheFor(Duration d) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(d, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
  }
}
