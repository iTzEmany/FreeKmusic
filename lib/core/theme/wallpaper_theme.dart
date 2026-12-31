import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show Color;
import 'package:path/path.dart' as p;

import 'cc_colors.dart';
import 'custom_theme.dart' show CcToken;

/// The `theme` setting value of «Sfondo del PC»: colours read from a file the desktop scripts write
/// (D-1558). It stays on this device; an app that does not know it shows Notte.
const kWallpaperTheme = 'wallpaper';

/// A theme file is a few hundred bytes.
const kMaxWallpaperThemeBytes = 64 * 1024;

/// `$XDG_CONFIG_HOME/freekmusic/themes/wallpaper.json`, else under `~/.config`; null without either.
File? wallpaperThemeFile(Map<String, String> env) {
  var config = env['XDG_CONFIG_HOME'] ?? '';
  if (!p.isAbsolute(config)) {
    final home = env['HOME'] ?? '';
    if (!p.isAbsolute(home)) return null;
    config = p.join(home, '.config');
  }
  return File(p.join(config, 'freekmusic', 'themes', 'wallpaper.json'));
}

final _hex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// The colours of the file's text. A token that is missing or not `#rrggbb` takes the built-in base
/// (Notte or Chiaro) and is named in `invalid`. Throws [FormatException] when the file is no theme.
({CcColors colors, List<String> invalid}) parseWallpaperTheme(String text) {
  final j = jsonDecode(text);
  if (j is! Map) throw const FormatException('not a JSON object');
  if (j['v'] != 1) throw FormatException('unknown version ${j['v']}');
  final base = switch (j['base']) {
    'dark' => CcColors.notte,
    'light' => CcColors.chiaro,
    final other => throw FormatException('unknown base $other'),
  };
  final raw = j['colors'];
  if (raw is! Map) throw const FormatException('no colors');
  final invalid = <String>[];
  Color read(CcToken t, Color fallback) {
    final v = raw[t.name];
    if (v is String && _hex.hasMatch(v)) return Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
    invalid.add(t.name);
    return fallback;
  }

  return (
    colors: CcColors(
      bg: read(CcToken.bg, base.bg),
      surface1: read(CcToken.surface1, base.surface1),
      surface2: read(CcToken.surface2, base.surface2),
      surface3: read(CcToken.surface3, base.surface3),
      accent: read(CcToken.accent, base.accent),
      accentSoft: read(CcToken.accentSoft, base.accentSoft),
      onAccent: read(CcToken.onAccent, base.onAccent),
      text: read(CcToken.text, base.text),
      textMuted: read(CcToken.textMuted, base.textMuted),
      textFaint: read(CcToken.textFaint, base.textFaint),
      heroBase: read(CcToken.heroBase, base.heroBase),
      error: read(CcToken.error, base.error),
      isLight: base.isLight,
    ),
    invalid: invalid,
  );
}
