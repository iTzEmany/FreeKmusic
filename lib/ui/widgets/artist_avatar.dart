import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/cover_ops.dart';
import '../theme/tokens.dart';
import 'artist_photo_key.dart';
import 'cover_image.dart';

/// 1–2 initials, upper case; «?» for an empty name.
String artistMonogram(String? name) {
  final words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  final first = String.fromCharCode(words.first.runes.first).toUpperCase();
  if (words.length == 1) return first;
  return first + String.fromCharCode(words[1].runes.first).toUpperCase();
}

/// Deterministic hue limited to violet–magenta–blue (250–320°).
double artistHue(String? name) {
  var h = 0;
  for (final r in (name ?? '').toLowerCase().runes) {
    h = (h * 31 + r) & 0x7fffffff;
  }
  return 250 + (h % 71);
}

/// Flat tint of the artist's hue, no gradient (ui-e-design); the text tone keeps contrast.
(Color back, Color text) artistTint(BuildContext context, String? name) {
  final hue = artistHue(name);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return (
    HSLColor.fromAHSL(1, hue, 0.38, dark ? 0.24 : 0.88).toColor(),
    HSLColor.fromAHSL(1, hue, 0.60, dark ? 0.88 : 0.25).toColor(),
  );
}

/// The one picture of an artist: hand-picked image (D-566), else downloaded photo,
/// else [coverKey], else [fallback]; a source that is gone or broken falls to the next.
class ArtistPicture extends ConsumerWidget {
  const ArtistPicture({
    super.key,
    required this.artistKey,
    required this.coverKey,
    required this.size,
    required this.fallback,
    this.height,
    this.alignment = Alignment.center,
  });

  final String? artistKey, coverKey;
  final double size;
  final double? height;
  final Alignment alignment;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = artistKey;
    final manual = key == null ? null : ref.watch(artistImagesProvider.select((m) => m.value?[key]));
    final photo = key == null ? null : ref.watch(artistPhotoKeyProvider(key));
    var picture = fallback;
    // Lowest first: each source wraps the ones it falls back to.
    for (final source in [coverKey, photo, manual].nonNulls) {
      picture = CoverImage(
        coverKey: source,
        size: size,
        height: height,
        alignment: alignment,
        radius: 0,
        fallback: picture,
      );
    }
    return picture;
  }
}

/// Circle with the picked image or the cover of the artist's most frequent album,
/// otherwise a monogram on a flat tint.
class ArtistAvatar extends ConsumerWidget {
  const ArtistAvatar({
    super.key,
    required this.name,
    required this.size,
    this.coverKey,
    this.artistKey,
    this.downloadedPhoto = false,
  });

  final String? name;
  final double size;
  final String? coverKey;

  /// Library key of the artist: a picked image (D-566) beats [coverKey].
  final String? artistKey;

  /// Also show the downloaded photo ([ArtistPicture]); off in the Library.
  final bool downloadedPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (downloadedPhoto) {
      return ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: ArtistPicture(
            artistKey: artistKey,
            coverKey: this.coverKey,
            size: size,
            fallback: _monogram(context),
          ),
        ),
      );
    }
    final coverKey = artistKey == null
        ? this.coverKey
        : ref.watch(artistImagesProvider.select((m) => m.value?[artistKey])) ?? this.coverKey;
    if (coverKey != null) {
      return ClipOval(
        child: CoverImage(coverKey: coverKey, size: size, radius: 0),
      );
    }
    return _monogram(context);
  }

  Widget _monogram(BuildContext context) {
    final (back, text) = artistTint(context, name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: back,
      ),
      child: Text(
        artistMonogram(name),
        textScaler: TextScaler.noScaling, // sized on the circle
        style: Theme.of(context).textTheme.titleSmall!.sized(size * 0.36).copyWith(
          color: text,
        ),
      ),
    );
  }
}
