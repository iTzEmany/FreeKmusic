import 'package:flutter/painting.dart';

import '../../core/theme/theme_background_model.dart';

/// The suggestions of the mockup `sfondi.html`.
const kPresetSunset = [Color(0xFFFF7A59), Color(0xFFFFC15E), Color(0xFFE0457B), Color(0xFF2B9EB3)];
const kPresetLagoon = [Color(0xFF12B5A5), Color(0xFF3E8EDE), Color(0xFFF0647A), Color(0xFFF4B942)];
const kPresetForest = [Color(0xFF2FBF71), Color(0xFFF2C94C), Color(0xFF18899B), Color(0xFFE86A4A)];
const kPresetRaspberry = [Color(0xFFE0457B), Color(0xFFFF9E7A), Color(0xFF7A2E8E), Color(0xFFF4D35E)];
const kPresetPaper = [Color(0xFFE8D5B5), Color(0xFFB5C99A), Color(0xFFF2A07B), Color(0xFF8FB8DE)];
const kPresetEmber = [Color(0xFFE5532D), Color(0xFFF2B48A), Color(0xFF2FA4B5), Color(0xFF7A1F3D)];

/// What a colour kind starts from before the user picks.
List<Color> defaultBackgroundColors(ThemeBackgroundKind kind) => switch (kind) {
  ThemeBackgroundKind.blobs => kPresetForest,
  ThemeBackgroundKind.waves => kPresetLagoon,
  _ => kPresetSunset,
};
