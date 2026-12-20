// Never flipped: real FK1/FK2 links made by 1.9.x, they must decode forever (FK3 is added beside them)
import 'dart:io';

import 'package:codecore/core/share/share_fragment.dart';
import 'package:flutter_test/flutter_test.dart';

const _expected = <String, (SharedKind, String, List<SharedRow>)>{
  'fk1_track': (SharedKind.track, 'Time', [SharedRow.id('abcdefgh0_1')]),
  'fk1_playlist': (SharedKind.playlist, 'Mix Estate', [SharedRow.id('dQw4w9WgXcQ'), SharedRow.id('9bZkp7q19f0'), SharedRow.id('A-b_C-d_E-f')]),
  'fk2_album_search': (SharedKind.album, 'Dark Side', [SharedRow.id('dQw4w9WgXcQ'), SharedRow.search('Pink Floyd', 'Time'), SharedRow.search('Pink Floyd', 'Money')]),
  'fk2_unicode': (SharedKind.playlist, 'Caff\u00e8 \u2615 \u65e5\u672c', [SharedRow.search('Fabri Fibra', 'Pi\u00f9 \u00e8 meglio'), SharedRow.id('9bZkp7q19f0'), SharedRow.search('\u5742\u672c\u9f8d\u4e00', '\u6218\u4e89 \ud83c\udfb5')]),
};

void main() {
  final links = {
    for (final l in File('test/fixtures/share/fk_old.txt').readAsLinesSync())
      if (l.isNotEmpty) l.split('\t')[0]: l.split('\t')[1],
  };

  test('the fixture holds the four links', () => expect(links.keys.toSet(), _expected.keys.toSet()));

  for (final e in _expected.entries) {
    test('${e.key} decodes with its kind, title and rows', () {
      final f = decodeShareFragment(links[e.key]!.split('#').last);
      expect((f.kind, f.title), (e.value.$1, e.value.$2));
      expect(f.rows, e.value.$3);
    });
  }
}
