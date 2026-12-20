// Stays true after giro-natale (fase 243 net for the unknown-kind work of fase 255): saved v1 themes must read and write back unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/theme/custom_theme.dart';
import 'package:flutter_test/flutter_test.dart';

String _fixture(String name) => File('test/fixtures/prefs/$name').readAsStringSync();

void main() {
  const files = {
    'custom_themes_v1_solid.json': ThemeBackgroundKind.solid,
    'custom_themes_v1_gradient.json': ThemeBackgroundKind.gradient,
    'custom_themes_v1_image.json': ThemeBackgroundKind.image,
  };

  for (final e in files.entries) {
    test('${e.key}: decode then encode gives the same JSON', () {
      final raw = _fixture(e.key);
      final themes = CustomThemes.decode(raw);
      expect(themes.items, hasLength(1));
      expect(themes.items.single.background.kind, e.value);
      expect(jsonDecode(themes.encode()), jsonDecode(raw));
      // and a second round trip changes nothing
      expect(CustomThemes.decode(themes.encode()).items.single, themes.items.single);
    });
  }

  test('the three kinds keep their own fields', () {
    final solid = CustomThemes.decode(_fixture('custom_themes_v1_solid.json')).items.single;
    expect((solid.id, solid.name, solid.base.name), ('solid-1', 'Mare', 'oled'));
    expect(solid.overrides.keys.map((k) => k.name), ['bg', 'surface1', 'accent', 'text']);
    expect((solid.overrides[CcToken.surface1]!.a * 255).round(), 0x80, reason: 'a surface keeps its alpha');
    final grad = CustomThemes.decode(_fixture('custom_themes_v1_gradient.json')).items.single.background;
    expect((grad.gradientEnd!.toARGB32(), grad.angle, grad.coverBackdrop), (0xFF401020, 135.0, false));
    final img = CustomThemes.decode(_fixture('custom_themes_v1_image.json')).items.single.background;
    expect((img.imagePath, img.dim, img.blur), ('/data/user/0/com.freekmusic.player/files/themes/img-1.jpg', 0.5, 8.0));
  });

  test('an unknown background kind reads as solid and the other themes are kept', () {
    final list = [
      for (final f in files.keys) (jsonDecode(_fixture(f)) as List).single as Map<String, Object?>,
    ];
    ((list[1]['background']) as Map)['kind'] = 'hologram';
    final themes = CustomThemes.decode(jsonEncode(list));
    expect(themes.items.map((t) => t.id), ['solid-1', 'grad-1', 'img-1']);
    expect(themes.items[1].background.kind, ThemeBackgroundKind.solid);
    expect(themes.items[2].background.kind, ThemeBackgroundKind.image);
    expect(themes.items[0], CustomThemes.decode(_fixture('custom_themes_v1_solid.json')).items.single);
  });
}
