import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter/painting.dart';

/// The names are saved: only ever add at the end. From [mesh] on they are the
/// colour kinds (format v2).
enum ThemeBackgroundKind { solid, gradient, image, mesh, blobs, waves, cover }

/// What sits behind the pages: the theme's background colour alone, a
/// gradient from it to [gradientEnd], a picture from a file, or colours
/// ([colors], or those of the cover playing).
@immutable
class ThemeBackground {
  const ThemeBackground({
    this.kind = ThemeBackgroundKind.solid,
    this.gradientEnd,
    this.angle = 180,
    this.imagePath,
    this.dim = 0.35,
    this.blur = 0,
    this.coverBackdrop = true,
    this.colors = const [],
    this.variant = 0,
    this.animated = false,
    this.intensity = _baseIntensity,
    this.clamped = false,
    this.rawKind,
  });

  static const _baseIntensity = 0.9;

  final ThemeBackgroundKind kind;

  /// The colour the gradient ends in (it starts in the theme's `bg`).
  final Color? gradientEnd;

  /// Degrees, 0 = towards the top, 90 = towards the right, 180 = towards the bottom.
  final double angle;

  /// A file in the app's own folder (copied there when picked).
  final String? imagePath;

  /// 0..1: how much black is laid over the picture so text stays readable.
  final double dim;

  /// 0..20: blur radius of the picture.
  final double blur;

  /// Now playing keeps the tint of the cover (true) or shows this background.
  final bool coverBackdrop;

  /// 2..4 opaque colours of mesh, blobs and waves, as picked: painters use
  /// `safeBackgroundColors`.
  final List<Color> colors;

  /// 0 = version A, 1 = version B.
  final int variant;
  final bool animated;

  /// 0.3..1: how far the colours go from the theme's background.
  final double intensity;

  /// A picture picked since fase 253: its channels are held within the
  /// legibility limit (older ones are shown as they are).
  final bool clamped;

  /// The name of a kind this version does not know (painted solid), written
  /// back as it was until the user picks a kind.
  final String? rawKind;

  /// A kind drawn from colours, with enough of them to be drawn.
  bool get isColored => isCustom && kind.index >= ThemeBackgroundKind.mesh.index;

  /// A background that needs more than the plain colour.
  bool get isCustom => switch (kind) {
    ThemeBackgroundKind.solid => false,
    ThemeBackgroundKind.gradient => gradientEnd != null,
    ThemeBackgroundKind.image => imagePath != null,
    ThemeBackgroundKind.mesh || ThemeBackgroundKind.blobs || ThemeBackgroundKind.waves => colors.length >= 2,
    ThemeBackgroundKind.cover => true,
  };

  ThemeBackground copyWith({
    ThemeBackgroundKind? kind,
    Color? gradientEnd,
    bool clearGradientEnd = false,
    double? angle,
    String? imagePath,
    bool clearImage = false,
    double? dim,
    double? blur,
    bool? coverBackdrop,
    List<Color>? colors,
    int? variant,
    bool? animated,
    double? intensity,
    bool? clamped,
  }) => ThemeBackground(
    kind: kind ?? this.kind,
    gradientEnd: clearGradientEnd ? null : gradientEnd ?? this.gradientEnd,
    angle: angle ?? this.angle,
    imagePath: clearImage ? null : imagePath ?? this.imagePath,
    dim: dim ?? this.dim,
    blur: blur ?? this.blur,
    coverBackdrop: coverBackdrop ?? this.coverBackdrop,
    colors: colors ?? this.colors,
    variant: variant ?? this.variant,
    animated: animated ?? this.animated,
    intensity: intensity ?? this.intensity,
    clamped: !clearImage && (clamped ?? this.clamped),
    rawKind: kind == null ? rawKind : null,
  );

  Map<String, Object?> toJson() => {
    'kind': rawKind ?? kind.name,
    if (gradientEnd != null) 'gradientEnd': gradientEnd!.toARGB32(),
    'angle': angle,
    if (imagePath != null) 'imagePath': imagePath,
    'dim': dim,
    'blur': blur,
    'coverBackdrop': coverBackdrop,
    // Only when not the default, so a v1 theme is written as it was.
    if (colors.isNotEmpty) 'colors': [for (final c in colors) c.toARGB32()],
    if (variant != 0) 'variant': variant,
    if (animated) 'animated': true,
    if (intensity != _baseIntensity) 'intensity': intensity,
    if (clamped) 'clamped': true,
  };

  static ThemeBackground fromJson(Object? j) {
    if (j is! Map) return const ThemeBackground();
    double num01(Object? v, double min, double max, double fallback) =>
        v is num && v.isFinite ? v.toDouble().clamp(min, max) : fallback;
    final end = j['gradientEnd'];
    final path = j['imagePath'];
    final name = j['kind'];
    final kind = ThemeBackgroundKind.values.asNameMap()[name];
    final colors = j['colors'];
    return ThemeBackground(
      kind: kind ?? ThemeBackgroundKind.solid,
      rawKind: kind == null && name is String && name.isNotEmpty && name.length <= 64 ? name : null,
      colors: colors is List
          ? List.unmodifiable(colors.whereType<int>().take(4).map((v) => _opaque(Color(v))))
          : const [],
      variant: j['variant'] == 1 ? 1 : 0,
      animated: j['animated'] == true,
      intensity: num01(j['intensity'], 0.3, 1, _baseIntensity),
      clamped: j['clamped'] == true,
      gradientEnd: end is int ? _opaque(Color(end)) : null,
      angle: num01(j['angle'], 0, 360, 180),
      imagePath: path is String && path.isNotEmpty ? path : null,
      dim: num01(j['dim'], 0, 0.8, 0.35),
      blur: num01(j['blur'], 0, 20, 0),
      coverBackdrop: j['coverBackdrop'] is bool
          ? j['coverBackdrop'] as bool
          : true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ThemeBackground &&
      other.kind == kind &&
      other.gradientEnd == gradientEnd &&
      other.angle == angle &&
      other.imagePath == imagePath &&
      other.dim == dim &&
      other.blur == blur &&
      other.coverBackdrop == coverBackdrop &&
      listEquals(other.colors, colors) &&
      other.variant == variant &&
      other.animated == animated &&
      other.intensity == intensity &&
      other.clamped == clamped &&
      other.rawKind == rawKind;

  @override
  int get hashCode => Object.hash(
    kind,
    gradientEnd,
    angle,
    imagePath,
    dim,
    blur,
    coverBackdrop,
    Object.hashAll(colors),
    variant,
    animated,
    intensity,
    clamped,
    rawKind,
  );
}

Color _opaque(Color c) => c.withAlpha(0xFF);
