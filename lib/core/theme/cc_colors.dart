import 'package:material_ui/material_ui.dart';

/// Visual tokens of docs/storico/fasi/fase-11 («Sistema visivo»). Widgets read them through
/// `context.cc`; no hex literals outside this file.
@immutable
class CcColors extends ThemeExtension<CcColors> {
  const CcColors({
    required this.bg,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.heroBase,
    required this.error,
    this.isLight = false,
    this._accentText,
  });

  final Color bg, surface1, surface2, surface3;
  final Color accent, accentSoft, onAccent;

  /// The accent as text: [accent] itself, except over coloured backgrounds, where a fill
  /// only needs 3:1 and text 4.5:1. Derived, never a token of a saved theme.
  Color get accentText => _accentText ?? accent;
  final Color? _accentText;
  final Color text, textMuted, textFaint;
  final Color heroBase, error;

  /// The one 1 dp separator colour (D-55).
  Color get separator => surface2;

  /// A light palette: dark text on light surfaces.
  final bool isLight;

  static const notte = CcColors(
    bg: Color(0xFF07050C),
    surface1: Color(0xFF120E1C),
    surface2: Color(0xFF1D1630),
    surface3: Color(0xFF2A2140),
    accent: Color(0xFFA06BFF),
    accentSoft: Color(0xFFD9C8FF),
    onAccent: Color(0xFF12081F),
    text: Color(0xFFF4F0FA),
    textMuted: Color(0xFFB3AAC2),
    textFaint: Color(0xFF887F99),
    heroBase: Color(0xFF3B1F70),
    error: Color(0xFFFF6B81),
  );

  static final oled = notte.copyWith(bg: Colors.black);

  static const chiaro = CcColors(
    bg: Color(0xFFFAF8FD),
    surface1: Color(0xFFF2EEF9),
    surface2: Color(0xFFE9E3F4),
    surface3: Color(0xFFDAD1EB),
    accent: Color(0xFF6A35D8),
    accentSoft: Color(0xFF5B2BBE),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF1B1427),
    textMuted: Color(0xFF5C5170),
    textFaint: Color(0xFF6D6280),
    heroBase: Color(0xFFE6DAFA),
    error: Color(0xFFB01B33),
    isLight: true,
  );

  @override
  CcColors copyWith({Color? bg, Color? accent, Color? surface1, Color? surface2, Color? textMuted}) => CcColors(
    accentText: _accentText,
    bg: bg ?? this.bg,
    surface1: surface1 ?? this.surface1,
    surface2: surface2 ?? this.surface2,
    surface3: surface3,
    accent: accent ?? this.accent,
    accentSoft: accentSoft,
    onAccent: onAccent,
    text: text,
    textMuted: textMuted ?? this.textMuted,
    textFaint: textFaint,
    heroBase: heroBase,
    error: error,
    isLight: isLight,
  );

  // By value: a page that derives its own colours rebuilds a new one each frame, and the theme must not read that as a change (it would animate).
  List<Object> get _all => [bg, surface1, surface2, surface3, accent, accentSoft, onAccent, text, textMuted, textFaint, heroBase, error, isLight, accentText];

  @override
  bool operator ==(Object other) {
    if (other is! CcColors) return false;
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);

  @override
  CcColors lerp(ThemeExtension<CcColors>? other, double t) =>
      other is CcColors && t >= 0.5 ? other : this;
}
