import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import 'memory_providers.dart';

/// The music of one format (lower-case name), for the Memoria format page.
final memoryFormatTracksProvider = StreamProvider.autoDispose
    .family<List<Track>, String>(
      (ref, format) =>
          ref.watch(memoryQueriesProvider).watchTracksOfFormat(format),
    );
