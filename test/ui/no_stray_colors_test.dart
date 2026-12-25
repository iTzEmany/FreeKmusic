import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A theme can be any colours the user picks, so no widget may hold a colour
/// of its own: they all come from `context.cc` (lib/ui/theme/tokens.dart).
void main() {
  // Files that must keep a fixed colour, and why.
  const allowed = {
    // A QR code is only read reliably as dark on white, in any theme.
    'lib/ui/screens/share/manual_share.dart',
    'lib/ui/screens/jam/jam_remote_sheets.dart',
    // The picker paints the hue/saturation/brightness gradients of the colour being chosen.
    'lib/ui/widgets/color_picker.dart',
    // The share card is an always-dark image drawn off screen (D-712): the notte tokens and a white QR ground, in any theme.
    'lib/ui/widgets/share_card_maker.dart',
    'lib/ui/widgets/share_card.dart',
    // The equalizer overlay on a cover is black 67% with white bars, whatever the theme (the cover under it is any colour).
    'lib/ui/widgets/equalizer_bars.dart',
    // The full-screen video sits on black in every theme.
    'lib/ui/screens/now_playing/karaoke_video_fullscreen.dart',
  };
  final literal = RegExp(r'Color\(\s*0x|Colors\.(?!transparent\b)[a-zA-Z]');

  test('no hex colour and no named material colour outside lib/ui/theme and lib/core/theme (bar a few justified files)', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') ||
          path.startsWith('lib/ui/theme/') ||
          path.startsWith('lib/core/theme/') ||
          path.startsWith('lib/l10n/') ||
          allowed.contains(path)) {
        continue;
      }
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        if (literal.hasMatch(code)) offenders.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'use context.cc instead:\n${offenders.join('\n')}');
  });

  test('the allowed files really still need their exception', () {
    for (final path in allowed) {
      expect(File(path).readAsStringSync(), matches(literal), reason: '$path no longer needs to be allowed');
    }
  });

  test('no colour turned into text: compiled apps drop Color.toString, so a key made of it never changes', () {
    final asText = RegExp(r'\$\{?[\w.]*(\.bg\b|\b\w*[cC]olors?\b|\b\w*[aA]ccent\w*\b)(\}|(?=[^\w.(]))|\b(\w*[cC]olors?|_safe)\.join\(');
    expect(r"'$size ${widget.colors.bg}'", matches(asText));
    expect(r"'${_safe.join()}'", matches(asText));
    expect(r"'${c.bg.toARGB32()}'", isNot(matches(asText)));
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.endsWith('.g.dart') || path.startsWith('lib/l10n/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (asText.hasMatch(lines[i].split('//').first)) offenders.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'compare values, or use toARGB32():\n${offenders.join('\n')}');
  });
}
