import 'dart:io';

import 'package:flutter/painting.dart' show ImageCache;

import '../../core/app_log.dart';
import '../../core/memory_budget.dart';

/// Most decoded images kept, on every platform (Flutter's default is 1000).
const kImageCacheMaxCount = 1000;

/// The one place that caps the [cache], on every platform: bytes from
/// [imageCacheBytes] (the phone's RAM is read only on Android, through
/// [readMeminfo]), and a count of [kImageCacheMaxCount].
Future<void> applyImageCacheCap(
  ImageCache cache, {
  required bool android,
  Future<String> Function() readMeminfo = _readMeminfo,
}) async {
  int? total;
  if (android) {
    try {
      total = memTotalKb(await readMeminfo());
    } on FileSystemException catch (e) {
      AppLog.d('meminfo unreadable', e);
    }
  }
  cache
    ..maximumSize = kImageCacheMaxCount
    ..maximumSizeBytes = imageCacheBytes(total);
}

Future<String> _readMeminfo() => File('/proc/meminfo').readAsString();
