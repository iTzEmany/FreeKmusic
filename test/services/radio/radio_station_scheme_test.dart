import 'package:codecore/core/radio/radio_station.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final bad in ['file:///etc/passwd', 'rtsp://h/s', 'content://x/y', 'ftp://h/s']) {
    test('a station with the address $bad is dropped', () {
      expect(RadioStation.fromApi({'stationuuid': 'a', 'url_resolved': bad}), isNull);
      expect(RadioStation.fromApi({'stationuuid': 'a', 'url': bad}), isNull);
      expect(RadioStation.fromJson({'id': 'a', 'streamUrl': bad}), isNull);
    });
  }

  test('an address without a host is dropped', () {
    expect(RadioStation.fromApi({'stationuuid': 'a', 'url': 'http://'}), isNull);
    expect(RadioStation.fromApi({'stationuuid': 'a', 'url': 'https:///path'}), isNull);
  });

  test('http and https addresses are kept', () {
    expect(RadioStation.fromApi({'stationuuid': 'a', 'url': 'HTTP://h/s'}), isNotNull);
    expect(RadioStation.fromJson({'id': 'a', 'streamUrl': 'https://h/s'}), isNotNull);
  });
}
