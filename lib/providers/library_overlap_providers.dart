import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/online/yt_types.dart' show YtResult;
import '../services/online/catalog/library_overlap.dart';
import 'library_mark_providers.dart' show MarkSubject;
import 'library_providers.dart';

/// The library's songs of the artist called [name] (as YouTube Music writes
/// it), to mark online songs that are already there. Empty overlap when the
/// library has no such artist.
final localOverlapProvider = Provider.autoDispose.family<LibraryOverlap, String>((ref, name) {
  final artist = localArtistFor(name, ref.watch(artistsProvider).value ?? const []);
  if (artist == null) return LibraryOverlap(const []);
  return LibraryOverlap(ref.watch(artistTracksProvider(artist.key)).value ?? const []);
});

extension OverlapMark on LibraryOverlap {
  /// The mark of [r] on a page of this artist: «your file», or «saved» (removable) when only a stream of it is saved.
  MarkSubject mark(YtResult r) => MarkSubject.online(r, owned: owns(r), keys: [r.indexKey, ...streamKeysOf(r)]);
}
