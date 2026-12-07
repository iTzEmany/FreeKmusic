import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native (non-Dart) components bundled in the app -> the shared license text
/// appended to their notice in `assets/licenses/<component>.txt` (F-857).
@visibleForTesting
const nativeLicenseComponents = <String, String>{
  'NewPipeExtractor': 'gpl-3.0',
  'youtubedl-android': 'gpl-3.0',
  'yt-dlp': 'unlicense',
  'ffmpeg': 'lgpl-2.1',
  'libmpv': 'lgpl-2.1',
  'onnxruntime': 'mit',
  'lofty': 'mit',
  'rusty-chromaprint': 'mit',
  'flutter_rust_bridge': 'mit',
  'symphonia': 'mpl-2.0',
  'libsodium': 'isc',
};

/// Shows each native component in Flutter's license page.
void registerNativeLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final e in nativeLicenseComponents.entries) {
      final notice = await rootBundle.loadString('assets/licenses/${e.key}.txt');
      final text = await rootBundle.loadString('assets/licenses/${e.value}.txt');
      yield LicenseEntryWithLineBreaks([e.key], '$notice\n$text');
    }
  });
}
