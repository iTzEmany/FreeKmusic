import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'enrich_completer_providers.dart';

/// The line «Sto cercando generi più precisi, N di M» (phase 273): null while no search runs.
final genreSearchProgressProvider = Provider<({int done, int total})?>(
  (ref) => ref.watch(enrichCompleterProvider.select((s) => s.genres)),
);
