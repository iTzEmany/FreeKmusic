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

  test('a v1 theme is re-encoded byte for byte', () {
    // What 1.10 wrote for the three fixtures (the files are hand-made, in another key order).
    const written = {
      'custom_themes_v1_solid.json': '[{"v":1,"id":"solid-1","name":"Mare","base":"oled",'
          '"colors":{"bg":4279244832,"surface1":2149591088,"accent":4293467747,"text":4294111986},'
          '"background":{"kind":"solid","angle":180.0,"dim":0.35,"blur":0.0,"coverBackdrop":true}}]',
      'custom_themes_v1_gradient.json': '[{"v":1,"id":"grad-1","name":"Tramonto","base":"notte",'
          '"colors":{"bg":4279898160,"accent":4294930499},'
          '"background":{"kind":"gradient","gradientEnd":4282388512,"angle":135.0,"dim":0.35,"blur":0.0,"coverBackdrop":false}}]',
      'custom_themes_v1_image.json': '[{"v":1,"id":"img-1","name":"Foto","base":"notte","colors":{"bg":4278848010},'
          '"background":{"kind":"image","angle":180.0,'
          '"imagePath":"/data/user/0/com.freekmusic.player/files/themes/img-1.jpg","dim":0.5,"blur":8.0,"coverBackdrop":false}}]',
    };
    for (final e in written.entries) {
      expect(CustomThemes.decode(e.value).encode(), e.value, reason: e.key);
      expect(CustomThemes.decode(e.value), isA<CustomThemes>().having((t) => t.items.single, 'theme',
          CustomThemes.decode(_fixture(e.key)).items.single));
    }
  });

  Map<String, Object?> v2(String kind, [Map<String, Object?> more = const {}]) => {
        'v': 2,
        'id': 'two',
        'name': 'Due',
        'base': 'notte',
        'colors': <String, Object?>{},
        'background': {
          'kind': kind,
          'angle': 180.0,
          'dim': 0.35,
          'blur': 0.0,
          'coverBackdrop': true,
          'colors': [0xFF112233, 0xFF445566, 0xFF778899],
          'variant': 1,
          'animated': true,
          'intensity': 0.5,
          ...more,
        },
      };

  test('a v2 theme round trips; default new fields are not written', () {
    for (final kind in ['mesh', 'blobs', 'waves', 'cover']) {
      final raw = jsonEncode(v2(kind));
      expect(CustomTheme.decode(raw)!.encode(), raw, reason: kind);
    }
    const plain = CustomTheme(id: 'p', name: 'P', background: ThemeBackground(kind: ThemeBackgroundKind.cover));
    final j = plain.toJson();
    expect(j['v'], 2);
    expect((j['background'] as Map).keys, ['kind', 'angle', 'dim', 'blur', 'coverBackdrop']);
  });

  test('an unknown future kind paints solid and is written back until the kind changes', () {
    final raw = jsonEncode(v2('hologram'));
    final t = CustomTheme.decode(raw)!;
    expect((t.background.kind, t.background.rawKind, t.background.isCustom), (ThemeBackgroundKind.solid, 'hologram', false));
    expect(t.background.colors, hasLength(3));
    expect(t.encode(), raw);
    // Editing something else keeps the name, picking a kind drops it.
    expect(t.copyWith(background: t.background.copyWith(dim: 0.5)).encode(), contains('hologram'));
    final picked = t.copyWith(background: t.background.copyWith(kind: ThemeBackgroundKind.solid));
    expect(picked.encode(), isNot(contains('hologram')));
    expect(picked.toJson()['v'], 1);
  });

  test('hostile values never throw and never lose the other fields', () {
    ThemeBackground parse(Map<String, Object?> j) => ThemeBackground.fromJson({'kind': 'mesh', 'dim': 0.5, ...j});
    for (final colors in <Object?>[null, 7, 'red', <Object>[], [1], [double.nan, 'x', null, <int>[]]]) {
      final b = parse({'colors': colors});
      expect((b.isCustom, b.dim), (false, 0.5), reason: '$colors');
    }
    final nine = parse({'colors': ['x', 1.5, for (var i = 0; i < 100000; i++) i]});
    expect(nine.colors.map((c) => c.toARGB32()), [0xFF000000, 0xFF000001, 0xFF000002, 0xFF000003]);
    final odd = parse({'variant': 7, 'animated': 'yes', 'intensity': double.nan, 'angle': double.infinity});
    expect((odd.variant, odd.animated, odd.intensity, odd.angle, odd.dim), (0, false, 0.9, 180.0, 0.5));
    expect(parse({'intensity': -5}).intensity, 0.3);
    expect(parse({'intensity': 1e30}).intensity, 1.0);
    expect(ThemeBackground.fromJson({'kind': 5}).rawKind, isNull);
  });

  test('an app of version 1 reads a v2 list: solid background, no theme dropped', () {
    // ThemeBackground.fromJson of 1.9/1.10: three kinds, the other keys ignored.
    ({String kind, double dim}) old(Object? j) {
      final m = j as Map;
      const kinds = ['solid', 'gradient', 'image'];
      return (kind: kinds.contains(m['kind']) ? m['kind'] as String : 'solid', dim: (m['dim'] as num).toDouble());
    }

    final list = jsonDecode(CustomThemes([
      CustomTheme.fromJson(v2('mesh'))!,
      CustomThemes.decode(_fixture('custom_themes_v1_image.json')).items.single,
    ]).encode()) as List;
    expect([for (final e in list) old((e as Map)['background']).kind], ['solid', 'image']);
    // The token map it reads as `colors` is still the theme's, not the background's.
    expect([for (final e in list) (e as Map)['colors']], everyElement(isA<Map>()));
  });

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
