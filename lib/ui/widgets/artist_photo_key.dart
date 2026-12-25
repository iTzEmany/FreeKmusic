import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../services/covers/artist_photo_service.dart';
import 'cover_image.dart' show coverIndexProvider;

/// The cover key of the downloaded photo of a library artist key, null while
/// there is none (and always in the lite build). Reads only, asks nothing.
final artistPhotoKeyProvider = Provider.autoDispose.family<String?, String>((ref, artist) {
  if (!kEnableYoutube) return null;
  final key = ArtistPhotoService.coverKeyOf(artist);
  return ref.watch(coverIndexProvider.select((m) => m.containsKey(key))) ? key : null;
});
