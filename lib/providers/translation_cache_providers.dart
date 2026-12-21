import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/paths.dart';
import '../services/lyrics/translation_cache.dart';
import 'database_providers.dart' show trackRepositoryProvider;

/// `<appSupportDir>/translation_cache.json`; overridden in tests.
final translationCacheProvider = Provider<TranslationCache>(
  (ref) => TranslationCache(
    file: () async =>
        File(p.join(await appSupportDir(), translationCacheFileName)),
    liveIds: ref.read(trackRepositoryProvider).allIds,
  ),
);
