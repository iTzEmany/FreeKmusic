import 'package:codecore/services/audio/karaoke_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('set tells what is in use; a key left out keeps its value', () {
    final told = <Set<String>>[];
    final k = KaraokeLink()..onInUse = told.add;
    k.set(path: '/a');
    k.set(next: (id: 2, path: '/b'));
    expect(told, [{'/a'}, {'/a', '/b'}]);
    expect(k.path, '/a');
  });

  test('advanced takes the prepared base only for the matching id', () {
    final k = KaraokeLink()..set(next: (id: 2, path: '/b'));
    k.advanced(2);
    expect((k.path, k.next), ('/b', null));
    k.set(next: (id: 3, path: '/c'));
    k.advanced(4);
    expect((k.path, k.next), (null, null));
  });

  test('clearNext tells only when there was a next', () {
    var n = 0;
    final k = KaraokeLink()..onInUse = (_) => n++;
    k.clearNext();
    expect(n, 0);
    k.set(next: (id: 1, path: '/x'));
    k.clearNext();
    expect(n, 2);
  });

  test('needsReload: only a loaded non-radio item playing something else', () {
    final k = KaraokeLink()..set(path: '/a');
    expect(k.needsReload('/a', hasCurrent: true, isRadio: false), isFalse);
    expect(k.needsReload(null, hasCurrent: true, isRadio: false), isTrue);
    expect(k.needsReload(null, hasCurrent: false, isRadio: false), isFalse);
    expect(k.needsReload(null, hasCurrent: true, isRadio: true), isFalse);
  });
}
