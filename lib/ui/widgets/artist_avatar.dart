import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/cover_ops.dart';
import '../theme/tokens.dart';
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

/// Circle with the cover of the artist's most frequent album, otherwise a
/// monogram on a flat tint.
class ArtistAvatar extends ConsumerWidget {
  const ArtistAvatar({
    super.key,
    required this.name,
    required this.size,
    this.coverKey,
    this.artistKey,
  });

  final String? name;
  final double size;
  final String? coverKey;

  /// Library key of the artist: a picked image (D-566) beats [coverKey].
  final String? artistKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coverKey = artistKey == null
        ? this.coverKey
        : ref.watch(artistImagesProvider.select((m) => m.value?[artistKey])) ?? this.coverKey;
    if (coverKey != null) {
      return ClipOval(
        child: CoverImage(coverKey: coverKey, size: size, radius: 0),
      );
    }
    // Flat tint of the artist's hue, no gradient (ui-e-design); text tone keeps contrast.
    final hue = artistHue(name);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HSLColor.fromAHSL(1, hue, 0.38, dark ? 0.24 : 0.88).toColor(),
      ),
      child: Text(
        artistMonogram(name),
        style: Theme.of(context).textTheme.titleSmall!.sized(size * 0.36).copyWith(
          color: HSLColor.fromAHSL(1, hue, 0.60, dark ? 0.88 : 0.25).toColor(),
        ),
      ),
    );
  }
}
