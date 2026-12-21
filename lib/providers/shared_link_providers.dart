import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/online/search/shared_text.dart' show SharedText;

/// Opens the page of a share link pasted in the search (valid or not). Set by `main` (and tests) to `handleSharedPage`,
/// so the results do not import the pages (which would close an import cycle); null = pasted links are searched.
final sharedLinkOpenerProvider = Provider<void Function(BuildContext, WidgetRef, SharedText)?>((ref) => null);
