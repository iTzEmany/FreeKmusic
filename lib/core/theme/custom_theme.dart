import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable, mapEquals;
import 'package:flutter/painting.dart';

import 'background_contrast.dart';
import 'cc_colors.dart';
import 'palette.dart';
import 'theme_background_model.dart';

export 'palette.dart' show ensureContrast;
export 'theme_background_model.dart';

/// The twelve colours a theme is made of (the fields of [CcColors]).
enum CcToken {
  bg,
  surface1,
  surface2,
  surface3,
  accent,
  accentSoft,
  onAccent,
  text,
  textMuted,
  textFaint,
  heroBase,
  error,
}

/// Only the three surfaces may be see-through (D-551), never under 20 % opaque.
bool hasAlphaToken(CcToken t) =>
    t == CcToken.surface1 || t == CcToken.surface2 || t == CcToken.surface3;

const _minSurfaceAlpha = 0x33;

/// A colour is fully opaque in a theme: a see-through text would change with
/// what is behind it. A surface keeps its alpha, clamped to >= 20 %.
Color _fit(CcToken t, Color c) => c.withAlpha(
  hasAlphaToken(t) ? (c.a * 255).round().clamp(_minSurfaceAlpha, 0xFF) : 0xFF,
);

/// A theme the user made: a built-in theme as the starting point, the colours
/// they changed (`overrides`), and a background. Colours that were not changed
/// by hand follow the ones that were (the surfaces follow the background, the
/// muted texts follow the text…), so a theme can be made from three colours.
@immutable
class CustomTheme {
  const CustomTheme({
    required this.id,
    required this.name,
    this.base = AppThemeId.notte,
    this.overrides = const {},
    this.background = const ThemeBackground(),
  });

  final String id;
  final String name;
  final AppThemeId base;

  /// Only the tokens the user set; the others are derived in [resolve].
  final Map<CcToken, Color> overrides;
  final ThemeBackground background;

  CustomTheme copyWith({
    String? name,
    AppThemeId? base,
    Map<CcToken, Color>? overrides,
    ThemeBackground? background,
  }) => CustomTheme(
    id: id,
    name: name ?? this.name,
    base: base ?? this.base,
    overrides: overrides ?? this.overrides,
    background: background ?? this.background,
  );

  /// The same theme under another id (a copy, or an import).
  CustomTheme withId(String newId) => CustomTheme(
    id: newId,
    name: name,
    base: base,
    overrides: overrides,
    background: background,
  );

  /// What goes into a file for another device: a picture lives in this
  /// device's own folder, so it is left out.
  CustomTheme forExport() =>
      copyWith(background: background.copyWith(clearImage: true));

  @override
  bool operator ==(Object other) =>
      other is CustomTheme &&
      other.id == id &&
      other.name == name &&
      other.base == base &&
      mapEquals(other.overrides, overrides) &&
      other.background == background;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    base,
    Object.hashAllUnordered(
      overrides.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    background,
  );

  CustomTheme withColor(CcToken t, Color c) =>
      copyWith(overrides: {...overrides, t: _fit(t, c)});

  /// Back to the derived value for [t].
  CustomTheme withoutColor(CcToken t) =>
      copyWith(overrides: {...overrides}..remove(t));

  /// The colours this theme shows, every one of the twelve filled in.
  CcColors resolve() {
    final b = buildPalette(base, CcAccent.viola);
    Color? o(CcToken t) => overrides[t];
    final bgSet = overrides.containsKey(CcToken.bg);
    final textSet = overrides.containsKey(CcToken.text);
    final accentSet = overrides.containsKey(CcToken.accent);

    final bg = o(CcToken.bg) ?? b.bg;
    // Light when dark text reads better on the background than light text.
    final light = bgSet ? bg.computeLuminance() > 0.18 : b.isLight;
    final text = o(CcToken.text) ?? (bgSet ? _textFor(bg, light) : b.text);

    // Surfaces step away from the background towards the text colour.
    Color surface(CcToken t, Color baseValue, double step) =>
        o(t) ??
        (bgSet ? Color.lerp(bg, text, light ? step * 0.85 : step)! : baseValue);

    final muted = bgSet || textSet;
    final accent = o(CcToken.accent) ?? b.accent;
    var textMuted = o(CcToken.textMuted) ?? (muted ? Color.lerp(text, bg, 0.35)! : b.textMuted);
    var textFaint = o(CcToken.textFaint) ?? (muted ? Color.lerp(text, bg, 0.6)! : b.textFaint);
    var accentShown = accent;
    Color? accentText;
    var accentSoft =
        o(CcToken.accentSoft) ?? (accentSet || bgSet ? accentSoftFor(accent, light) : b.accentSoft);
    var onAccent = o(CcToken.onAccent) ?? (accentSet ? onAccentFor(accent) : b.onAccent);
    var error = o(CcToken.error) ?? b.error;
    // Over colours the secondary texts get stronger, so the colours can stay
    // vivid, and every colour used on the page is made to read on them: text at
    // 4.5:1, the accent's fills only at 3:1 so it keeps its hue.
    if (background.isColored) {
      textMuted = textFaint = strongMuted(textMuted, text, bg);
      final worst = worstColored(textMuted, text, bg);
      // 4.6 like the muted text: room for the painters' rounding.
      Color read(Color c, [double min = 4.6]) => ensureContrast(ensureContrast(c, worst, min: min), bg, min: min);
      accentShown = read(accent, 3);
      accentText = read(accent);
      accentSoft = read(accentSoft);
      error = read(error);
      if (accentShown != accent && contrastRatio(onAccent, accentShown) < 4.5) {
        onAccent = onAccentFor(accentShown);
        // A mid tone can be too close to both inks: pure black or white then.
        if (contrastRatio(onAccent, accentShown) < 4.5) onAccent = readableOn(accentShown);
      }
    }
    return CcColors(
      bg: bg,
      surface1: surface(CcToken.surface1, b.surface1, 0.05),
      surface2: surface(CcToken.surface2, b.surface2, 0.10),
      surface3: surface(CcToken.surface3, b.surface3, 0.17),
      accent: accentShown,
      accentSoft: accentSoft,
      accentText: accentText,
      onAccent: onAccent,
      text: text,
      textMuted: textMuted,
      textFaint: textFaint,
      heroBase:
          o(CcToken.heroBase) ??
          (accentSet || bgSet ? heroFor(accent, light) : b.heroBase),
      error: error,
      isLight: light,
    );
  }

  /// Near-white or near-black, tinted a little with the background's hue.
  static Color _textFor(Color bg, bool light) {
    final hsl = HSLColor.fromColor(bg);
    return hsl
        .withSaturation((hsl.saturation * 0.3).clamp(0.0, 0.2))
        .withLightness(light ? 0.09 : 0.95)
        .toColor();
  }

  Map<String, Object?> toJson() => {
    // 2 only with a kind that version 1 does not have.
    'v': background.rawKind != null || background.kind.index >= ThemeBackgroundKind.mesh.index ? 2 : 1,
    'id': id,
    'name': name,
    'base': base.name,
    'colors': {
      for (final e in overrides.entries) e.key.name: e.value.toARGB32(),
    },
    'background': background.toJson(),
  };

  /// Null when [j] is not a theme (no id). Unknown tokens and colours that are
  /// not integers are dropped; a missing name becomes «Tema».
  static CustomTheme? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final colors = <CcToken, Color>{};
    final raw = j['colors'];
    if (raw is Map) {
      for (final t in CcToken.values) {
        final v = raw[t.name];
        if (v is int) colors[t] = _fit(t, Color(v));
      }
    }
    final name = j['name'];
    return CustomTheme(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name.trim() : 'Tema',
      base: appThemeIdFromName('${j['base']}'),
      overrides: colors,
      background: ThemeBackground.fromJson(j['background']),
    );
  }

  /// One theme as a file for «Esporta tema».
  String encode() => jsonEncode(toJson());

  static CustomTheme? decode(String raw) {
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }
}

/// How many themes the user can keep.
const kMaxCustomThemes = 20;

/// The user's themes, in the order they made them. Immutable.
@immutable
class CustomThemes {
  const CustomThemes([this.items = const []]);

  final List<CustomTheme> items;

  CustomTheme? byId(String id) {
    for (final t in items) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Adds [t], or replaces the one with the same id. Over [kMaxCustomThemes]
  /// a new one is refused (the list comes back unchanged).
  CustomThemes put(CustomTheme t) {
    final i = items.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      return CustomThemes([...items]..[i] = t);
    }
    if (items.length >= kMaxCustomThemes) return this;
    return CustomThemes([...items, t]);
  }

  CustomThemes remove(String id) => CustomThemes([
    for (final t in items)
      if (t.id != id) t,
  ]);

  String encode() => jsonEncode([for (final t in items) t.toJson()]);

  /// A damaged list gives an empty one; damaged entries are skipped.
  static CustomThemes decode(String? raw) {
    if (raw == null || raw.isEmpty) return const CustomThemes();
    try {
      final j = jsonDecode(raw);
      if (j is! List) return const CustomThemes();
      final seen = <String>{};
      final out = <CustomTheme>[];
      for (final e in j) {
        final t = CustomTheme.fromJson(e);
        if (t != null && seen.add(t.id) && out.length < kMaxCustomThemes) {
          out.add(t);
        }
      }
      return CustomThemes(out);
    } on FormatException {
      return const CustomThemes();
    }
  }
}

/// `theme` setting value of the custom theme [id].
String customThemeSettingValue(String id) => 'custom:$id';

/// The id in a `theme` setting like `custom:abc`, or null for a built-in one.
String? customThemeIdOf(String setting) =>
    setting.startsWith('custom:') ? setting.substring(7) : null;

/// True when any pair of the editor's contrast list (text, muted text, on-accent,
/// accent) is under its minimum. Only a warning: colours are never changed (D-07, D-13).
///
/// With [background] the primary and muted texts are also checked on its colours ([cover]:
/// those of the cover, for that kind; [imagePoint]: see `worstPixel`).
bool hasLowContrastText(
  CcColors c, {
  ThemeBackground background = const ThemeBackground(),
  List<Color> cover = const [],
  Color? imagePoint,
}) =>
    contrastRatio(c.text, c.bg) < 4.5 ||
    contrastRatio(c.textMuted, Color.alphaBlend(c.surface1, c.bg)) < 4.5 ||
    contrastRatio(c.onAccent, c.accent) < 4.5 ||
    contrastRatio(c.accent, c.bg) < 3 ||
    [
      ...safeBackgroundColors(background, c, cover: cover),
      if (background.kind == ThemeBackgroundKind.gradient) ?background.gradientEnd,
      if (background.kind == ThemeBackgroundKind.image) ?imagePoint,
    ].any((w) => contrastRatio(c.textMuted, w) < 4.5 || contrastRatio(c.text, w) < 4.5);
