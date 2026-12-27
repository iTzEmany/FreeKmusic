// The drawings of the genre tiles (270.19), on a 24 x 24 grid: stroked paths, see [GenreSignPainter].
import 'dart:math' show cos, sin;
import 'dart:typed_data';
import 'dart:ui';

/// A dot: a circle smaller than the stroke, so it reads as filled.
void _dot(Path p, double x, double y) => p.addOval(Rect.fromCircle(center: Offset(x, y), radius: .4));

void _circle(Path p, double x, double y, double r) => p.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

void _box(Path p, double x, double y, double w, double h, double r) =>
    p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));

/// A lollipop: the swirl and the stick.
Path popSign() {
  final p = Path();
  _circle(p, 12, 9, 7.5);
  p
    ..moveTo(12, 9)
    ..cubicTo(12, 7.8, 14, 7.8, 14, 9.3)
    ..cubicTo(14, 11.8, 9.5, 11.8, 9.5, 8.8)
    ..cubicTo(9.5, 4.8, 16.5, 4.6, 16.6, 9.5)
    ..moveTo(12, 16.5)
    ..lineTo(12, 22);
  return p;
}

/// The boot with its heel and toe, Sicily, and a note in the sea beside it.
Path italySign() => Path()
  // The Alps, the Adriatic side down to the heel, the arch, the toe and back up the west coast.
  ..moveTo(6, 5)
  ..cubicTo(7.5, 2.5, 10, 3.2, 12, 2.2)
  ..lineTo(16, 3)
  ..lineTo(14.8, 6.2)
  ..lineTo(17.5, 10.5)
  ..lineTo(22, 13.5)
  ..lineTo(21.3, 16.3)
  ..lineTo(18.3, 14.5)
  ..cubicTo(16.5, 15.5, 17.8, 17, 18.8, 17.8)
  ..lineTo(16, 21.5)
  ..lineTo(15.5, 17.8)
  ..cubicTo(13.5, 16, 14, 14.5, 12, 13)
  ..cubicTo(9.8, 11.5, 10, 9.3, 9.3, 8.3)
  ..lineTo(6.5, 8.5)
  ..close()
  // Sicily.
  ..moveTo(9, 20)
  ..lineTo(13.8, 20.3)
  ..lineTo(12.3, 23)
  ..close()
  // The note.
  ..addOval(const Rect.fromLTWH(2, 17, 3.8, 3.2))
  ..moveTo(5.8, 18.6)
  ..lineTo(5.8, 12)
  ..lineTo(8.3, 13.5);

/// A treble clef.
Path clefSign() => Path()
  ..moveTo(9.5, 20)
  ..cubicTo(10, 23, 15, 22.8, 14.3, 18.8)
  ..lineTo(11.2, 5.5)
  ..cubicTo(10.4, 1.8, 15.6, .2, 15.4, 4.3)
  ..cubicTo(15.2, 8.8, 6, 10.6, 6, 15)
  ..cubicTo(6, 18, 9, 19.3, 12, 19.3)
  ..cubicTo(15.6, 19.3, 18, 17.5, 18, 14.8)
  ..cubicTo(18, 12.2, 15.8, 10.8, 13.4, 11)
  ..cubicTo(10.8, 11.2, 9.3, 12.8, 9.4, 14.6)
  ..cubicTo(9.5, 15.7, 10.2, 16.4, 11, 16.8);

Path micSign() {
  final p = Path();
  _circle(p, 15.5, 8.5, 5.5);
  return p
    ..moveTo(11, 11.7)
    ..lineTo(4.2, 18.3)
    ..lineTo(5.7, 19.8)
    ..lineTo(12.5, 13.2)
    ..moveTo(12, 6.5)
    ..lineTo(17.5, 12)
    ..moveTo(4.8, 19.2)
    ..cubicTo(4, 20.1, 3.6, 21.2, 2, 21.2);
}

Path guitarSign() => Path()
  ..moveTo(11.2, 9.6)
  ..cubicTo(9.9, 8.7, 8.9, 9.9, 8, 10.6)
  ..cubicTo(6.6, 11.6, 3.4, 10.9, 2.7, 13.9)
  ..cubicTo(2, 17.1, 5.8, 21.7, 9.3, 21.3)
  ..cubicTo(12.5, 20.9, 11.8, 17.7, 13, 16.4)
  ..cubicTo(13.9, 15.4, 15.8, 15.9, 15.7, 14.3)
  ..cubicTo(15.6, 13.4, 14.8, 13.1, 14.1, 12.7)
  ..moveTo(11.8, 12.2)
  ..lineTo(19.2, 4.8)
  ..moveTo(18, 3.9)
  ..lineTo(20, 2.1)
  ..lineTo(21.9, 4)
  ..lineTo(20.1, 6)
  ..moveTo(7.3, 14.3)
  ..lineTo(9.7, 16.7);

Path deckSign() {
  final p = Path();
  _box(p, 2.5, 4, 19, 16, 2.5);
  _circle(p, 9.8, 12, 5);
  _dot(p, 9.8, 12);
  return p
    ..moveTo(18, 7.5)
    ..lineTo(18, 13.5)
    ..lineTo(15.7, 16.3);
}

/// A heart with a note in it.
Path soulSign() {
  final p = Path()
    ..moveTo(12, 21)
    ..cubicTo(12, 21, 2.5, 15.5, 2.5, 8.8)
    ..cubicTo(2.5, 3.7, 9.5, 2.4, 12, 6.8)
    ..cubicTo(14.5, 2.4, 21.5, 3.7, 21.5, 8.8)
    ..cubicTo(21.5, 15.5, 12, 21, 12, 21)
    ..close();
  _circle(p, 10.5, 13.5, 1.9);
  return p
    ..moveTo(12.4, 13.5)
    ..lineTo(12.4, 7.8)
    ..lineTo(15.4, 9.4);
}

Path maracasSign() {
  final p = Path();
  for (final (x, turn) in [(6.5, -.38), (17.5, .38)]) {
    // An ellipse tilted around its own centre.
    final head = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 8.4, height: 10.4));
    p.addPath(head, Offset.zero, matrix4: _tilt(turn, x, 7.5));
  }
  return p
    ..moveTo(8.4, 12.5)
    ..lineTo(10.7, 21.5)
    ..moveTo(15.6, 12.5)
    ..lineTo(13.3, 21.5);
}

/// A column-major matrix: rotate by [a], then move to ([x], [y]).
Float64List _tilt(double a, double x, double y) {
  final c = cos(a), s = sin(a);
  return Float64List.fromList([c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, x, y, 0, 1]);
}

Path tapeSign() {
  final p = Path();
  _box(p, 2.5, 5, 19, 14, 2);
  _circle(p, 8, 11, 2);
  _circle(p, 16, 11, 2);
  return p
    ..moveTo(10, 11)
    ..lineTo(14, 11)
    ..moveTo(6.5, 19)
    ..lineTo(8.2, 15.5)
    ..lineTo(15.8, 15.5)
    ..lineTo(17.5, 19);
}

Path saxSign() {
  final p = Path()
    ..moveTo(3.5, 4.5)
    ..lineTo(7, 3)
    ..cubicTo(9.3, 2, 11.5, 3.3, 11.5, 6)
    ..lineTo(11.5, 15)
    ..cubicTo(11.5, 16.8, 14.5, 16.8, 14.5, 15)
    ..lineTo(14.5, 13)
    ..lineTo(13, 10)
    ..lineTo(21.5, 10)
    ..lineTo(20, 13)
    ..lineTo(20, 15.5)
    ..cubicTo(20, 23.8, 7, 23.8, 7, 15.5)
    ..lineTo(7, 7)
    ..lineTo(4.5, 7.5)
    ..close();
  for (final y in const [9.3, 12.0, 15.0]) {
    _dot(p, 9.3, y);
  }
  return p;
}

/// Half the width of a finger of the horns.
const _knuckle = 1.65;

Path hornsSign() => Path()
  ..moveTo(6.5, 14)
  ..lineTo(6.5, 4.3)
  ..arcToPoint(const Offset(9.7, 4.3), radius: const Radius.circular(_knuckle))
  ..lineTo(9.7, 11.5)
  ..arcToPoint(const Offset(13, 11.5), radius: const Radius.circular(_knuckle))
  ..lineTo(13, 12.5)
  ..moveTo(13, 11.8)
  ..arcToPoint(const Offset(16.3, 11.8), radius: const Radius.circular(_knuckle))
  ..moveTo(16.3, 12.5)
  ..lineTo(16.3, 4.3)
  ..arcToPoint(const Offset(19.5, 4.3), radius: const Radius.circular(_knuckle))
  ..lineTo(19.5, 15)
  ..cubicTo(19.5, 19, 16.8, 21.8, 13, 21.8)
  ..cubicTo(10, 21.8, 8.3, 20.4, 7, 18.2)
  ..lineTo(4.5, 14.3)
  ..cubicTo(3.9, 13.1, 5.4, 11.9, 6.5, 12.9)
  ..lineTo(8.5, 15)
  ..lineTo(13.5, 15);

/// A cowboy hat.
Path hatSign() => Path()
  ..moveTo(6.3, 14.8)
  ..cubicTo(6.8, 10, 7.3, 5, 9.5, 5)
  ..cubicTo(10.6, 5, 10.9, 6, 12, 6)
  ..cubicTo(13.1, 6, 13.4, 5, 14.5, 5)
  ..cubicTo(16.7, 5, 17.2, 10, 17.7, 14.8)
  ..moveTo(6.6, 12)
  ..cubicTo(10, 13.2, 14, 13.2, 17.4, 12)
  ..moveTo(6.3, 14.8)
  ..cubicTo(4.8, 14.5, 3.4, 13.6, 2, 13.5)
  ..cubicTo(2.8, 17.1, 6.6, 19, 12, 19)
  ..cubicTo(17.4, 19, 21.2, 17.1, 22, 13.5)
  ..cubicTo(20.6, 13.6, 19.2, 14.5, 17.7, 14.8)
  ..cubicTo(14.2, 15.7, 9.8, 15.7, 6.3, 14.8);

Path ampSign() {
  final p = Path();
  _box(p, 3, 3.5, 18, 17, 2.5);
  p
    ..moveTo(3, 8.5)
    ..lineTo(21, 8.5);
  for (final x in const [7.0, 10.5, 14.0]) {
    _dot(p, x, 6);
  }
  _circle(p, 12, 14.5, 3.5);
  _dot(p, 12, 14.5);
  return p;
}

Path harmonicaSign() {
  final p = Path();
  _box(p, 2, 7.5, 20, 9, 1.8);
  p
    ..moveTo(2, 11)
    ..lineTo(22, 11);
  for (var x = 6.0; x <= 18; x += 3) {
    p
      ..moveTo(x, 13.8)
      ..lineTo(x, 16.5);
  }
  return p;
}

Path boomboxSign() {
  final p = Path();
  _box(p, 2, 8, 20, 12.5, 2.5);
  _circle(p, 7, 14.5, 3);
  _circle(p, 17, 14.5, 3);
  return p
    ..moveTo(6.5, 8)
    ..lineTo(6.5, 4.5)
    ..lineTo(17.5, 4.5)
    ..lineTo(17.5, 8)
    ..moveTo(11, 11.5)
    ..lineTo(13, 11.5);
}

/// A hand drum with its ropes.
Path drumSign() => Path()
  ..addOval(const Rect.fromLTWH(5, 2.5, 14, 5))
  ..moveTo(5, 5)
  ..cubicTo(5, 10, 8.5, 11.5, 9, 14.5)
  ..lineTo(7.5, 21.5)
  ..lineTo(16.5, 21.5)
  ..lineTo(15, 14.5)
  ..cubicTo(15.5, 11.5, 19, 10, 19, 5)
  ..moveTo(9, 14.5)
  ..lineTo(15, 14.5)
  ..moveTo(6.5, 8.5)
  ..lineTo(9, 14.5)
  ..lineTo(12, 7.5)
  ..lineTo(15, 14.5)
  ..lineTo(17.5, 8.5);

/// A clapper board.
Path clapperSign() {
  final p = Path();
  _box(p, 3, 10, 18, 11, 2);
  return p
    ..moveTo(3, 10)
    ..lineTo(3.8, 6)
    ..lineTo(20, 3)
    ..lineTo(21, 7)
    ..lineTo(3, 10)
    ..moveTo(9, 9)
    ..lineTo(8, 5.2)
    ..moveTo(15, 8)
    ..lineTo(14, 4.2);
}

/// A mandolin: the round body and its neck.
Path mandolinSign() {
  final p = Path()
    ..moveTo(12.5, 8.5)
    ..cubicTo(8.5, 8, 3, 13, 3, 17)
    ..cubicTo(3, 19.5, 4.5, 21, 7, 21)
    ..cubicTo(11, 21, 16, 15.5, 15.5, 11.5)
    ..close()
    ..moveTo(12, 12)
    ..lineTo(20, 4)
    ..moveTo(18.3, 2.3)
    ..lineTo(21.7, 5.7)
    ..moveTo(6, 15.5)
    ..lineTo(8.5, 18);
  _circle(p, 10, 14, 1.5);
  return p;
}

Path candleSign() {
  final p = Path();
  _box(p, 8.5, 11, 7, 11, 1.5);
  return p
    ..moveTo(12, 11)
    ..lineTo(12, 8.8)
    ..moveTo(12, 8.8)
    ..cubicTo(9.5, 8.8, 9.2, 5.8, 12, 2)
    ..cubicTo(14.8, 5.8, 14.5, 8.8, 12, 8.8);
}

Path balloonSign() => Path()
  ..addOval(const Rect.fromLTWH(5.5, 2, 13, 14.5))
  ..moveTo(12, 16.5)
  ..lineTo(10.8, 18.3)
  ..lineTo(13.2, 18.3)
  ..close()
  ..moveTo(12, 18.3)
  ..cubicTo(10, 19.8, 14, 20.8, 12, 22.5);

/// A dashed circle: nothing known.
Path noGenreSign() {
  final p = Path();
  for (var i = 0; i < 9; i++) {
    p.addArc(Rect.fromCircle(center: const Offset(12, 12), radius: 9), i * 6.2832 / 9, .38);
  }
  return p;
}
