import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/tag_repository.dart';
import '../data/rules/rule_ast.dart';
import 'database_providers.dart';
import 'cache_for.dart';

final tagsProvider = StreamProvider<List<TagSummary>>(
  (ref) => ref.watch(tagRepositoryProvider).watchAll(),
);

/// The tracks that carry the tag named [name] (the rule `tag:name`).
final tagTracksProvider = StreamProvider.autoDispose.family<List<Track>, String>(
  (ref, name) {
    ref.cacheFor(kFamilyCache);
    return ref
      .watch(trackRepositoryProvider)
      .watchByRules(RuleContains(RuleField.tag, name));
  });
