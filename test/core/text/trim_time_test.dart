import 'package:codecore/core/text/trim_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('m:ss, mm:ss, h:mm:ss and tenths parse to milliseconds', () {
    expect(parseTrimTime('0:35'), 35000);
    expect(parseTrimTime('3:50'), 230000);
    expect(parseTrimTime('12:05'), 725000);
    expect(parseTrimTime('1:02:03'), 3723000);
    expect(parseTrimTime(' 3:50.5 '), 230500);
    expect(parseTrimTime('0:00,7'), 700);
  });

  test('anything else is not a time', () {
    for (final bad in ['', 'abc', '35', '3:5', '3:60', '1:60:00', '-0:10', '3:50.55', '3:50.', ':30', '1:2:3:4', '3.50']) {
      expect(parseTrimTime(bad), isNull, reason: bad);
    }
  });

  test('format round-trips, tenths only when present', () {
    expect(formatTrimTime(35000), '0:35');
    expect(formatTrimTime(230500), '3:50.5');
    expect(parseTrimTime(formatTrimTime(230500)), 230500);
  });
}
