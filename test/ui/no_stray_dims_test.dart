import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Spacing, radii and durations come from the tokens in lib/ui/theme/tokens.dart
/// (CcDims, CcMotion, CcTiming); a widget does not hold a number of its own.
/// Anything that must stay a literal is listed below, with the reason.
/// The list can only shrink: an entry whose literal is gone fails the test.
/// Adding an entry needs a reason in the PR.
/// The line up to a `//` that sits outside a string literal.
String _stripComment(String l) {
  String? q;
  for (var i = 0; i < l.length; i++) {
    final c = l[i];
    if (q != null) {
      if (c == '\\') {
        i++;
      } else if (c == q) {
        q = null;
      }
    } else if (c == "'" || c == '"') {
      q = c;
    } else if (c == '/' && i + 1 < l.length && l[i + 1] == '/') {
      return l.substring(0, i);
    }
  }
  return l;
}

void main() {
  // `path|code` -> (allowed count, reason). The code is the matched text, whitespace collapsed.
  const allowed = <String, (int, String)>{
    'lib/ui/screens/activity/activity_log_entry.dart|EdgeInsets.fromLTRB(40, 0, CcDims.gap12, CcDims.gap4)': (1, 'one-off'),
    'lib/ui/screens/activity/activity_log_entry.dart|EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: 3)': (1, 'one-off'),
    'lib/ui/screens/activity/activity_log_screen.dart|EdgeInsets.only(top: CcDims.gap8, left: 36)': (2, 'one-off'),
    'lib/ui/screens/activity/proposals_screen.dart|EdgeInsets.symmetric(horizontal: CcDims.gap10, vertical: 3)': (1, 'one-off'),
    'lib/ui/screens/activity/proposals_screen.dart|EdgeInsets.symmetric(horizontal: CcDims.gap6, vertical: 1)': (1, 'one-off'),
    'lib/ui/screens/library/library_check/check_header.dart|SizedBox(height: 96)': (1, 'one-off'),
    'lib/ui/screens/lyrics/lyrics_view.dart|EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap24, CcDims.margin, 200)': (1, 'one-off'),
    'lib/ui/screens/move/move_screens.dart|EdgeInsets.only(right: i < 3 ? CcDims.gap6 : 0)': (1, 'index'),
    'lib/ui/screens/now_playing/now_playing_controls.dart|Duration(seconds: 30)': (1, 'tick'),
    'lib/ui/screens/now_playing/queue_sheet.dart|EdgeInsets.only(bottom: i == block - 1 ? CcDims.gap4 : 0)': (1, 'index'),
    'lib/ui/screens/now_playing/stream_cards_wait.dart|Duration(seconds: 20)': (1, 'wait'),
    'lib/ui/screens/now_playing/stream_cards_wait.dart|SizedBox(height: 52)': (1, 'one-off'),
    'lib/ui/screens/now_playing/stream_cards_wait.dart|SizedBox(height: 96)': (1, 'one-off'),
    'lib/ui/screens/online/shared_page_parts.dart|EdgeInsets.only(top: 1)': (1, 'one-off'), // optical nudge of the mockup
    'lib/ui/screens/online/shared_playlist_rows.dart|BorderRadius.circular(14)': (1, 'shape'), // mockup mosaic cover
    'lib/ui/screens/online/shared_playlist_rows.dart|BorderRadius.circular(10)': (1, 'shape'), // mockup «In libreria» badge
    'lib/ui/screens/online/shared_playlist_rows.dart|EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: 2)': (1, 'one-off'), // mockup badge padding
    'lib/ui/screens/online/shared_page_parts.dart|BorderRadius.circular(14)': (1, 'shape'), // mockup file chip
    'lib/ui/screens/online/shared_playlist_rows.dart|Duration(milliseconds: 900)': (1, 'shimmer'), // mockup loading pulse
    'lib/ui/screens/online/shared_track_screen.dart|BorderRadius.circular(11)': (1, 'shape'), // mockup cover radius
    'lib/ui/screens/settings/restore_dialog.dart|Duration(seconds: 5)': (1, 'step'),
    'lib/ui/screens/settings/update_page.dart|EdgeInsets.all(5)': (1, 'one-off'),
    'lib/ui/share/share_card_renderer.dart|Duration(seconds: 4)': (1, 'timeout'),
    'lib/ui/widgets/alpha_scroller.dart|Duration(milliseconds: 1500)': (1, 'fade'),
    'lib/ui/widgets/equalizer_bars.dart|Duration(milliseconds: 1800)': (1, 'loop'), // mockup .eq period
    'lib/ui/widgets/preview_cover.dart|Duration(seconds: 20)': (1, 'wait'),
    'lib/ui/widgets/progress_frame.dart|Radius.circular(7)': (1, 'shape'),
    'lib/ui/widgets/ring_progress.dart|Duration(seconds: 5)': (1, 'step'),
    'lib/ui/widgets/seek_bar.dart|Duration(seconds: 5)': (1, 'step'),
    'lib/ui/widgets/share_card.dart|BorderRadius.circular(32)': (2, 'shape'),
    'lib/ui/widgets/share_card.dart|EdgeInsets.all(72)': (1, 'one-off'),
    'lib/ui/widgets/skeleton.dart|Duration(milliseconds: 1400)': (1, 'shimmer'),
    'lib/ui/widgets/skeleton.dart|EdgeInsets.symmetric(horizontal: 1)': (1, 'one-off'),
    'lib/ui/widgets/skeleton.dart|Radius.circular(3)': (1, 'shape'),
    'lib/ui/widgets/smooth_position.dart|Duration(milliseconds: 100)': (1, 'interval'),
    'lib/ui/widgets/track_actions/menu.dart|Duration(milliseconds: 500)': (1, 'timeout'),
    'lib/ui/widgets/track_row/swipe.dart|Duration(milliseconds: 150)': (1, 'swipe'),
    'lib/ui/widgets/track_table.dart|SizedBox(width: 40)': (1, 'one-off'),
  };

  final spacing = RegExp(
    r'EdgeInsets(?:Directional)?\.(?:all|symmetric|only|fromLTRB)\([^()]*(?:\([^()]*\)[^()]*)*\)'
    r'|SizedBox\((?:width|height):\s*[\d.]+\)'
    r'|\b(?:spacing|runSpacing|mainAxisSpacing|crossAxisSpacing):\s*[\d.]+'
    r'|(?:Border)?Radius\.circular\(\s*[\d.]+\s*\)',
  );
  final duration = RegExp(r'Duration\(\s*(?:milliseconds|seconds|minutes)\s*:\s*\d+\s*,?\s*\)');
  // A bare number other than 0 (not part of an identifier like gap8 or of a decimal).
  final number = RegExp(r'(?<![\w.])(?!0(?![\d.]))\d+(?:\.\d+)?(?![\w.])');

  Map<String, int> scan() {
    final found = <String, int>{};
    for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.startsWith('lib/ui/theme/')) continue;
      final code = f.readAsLinesSync().map((l) => _stripComment(l)).join('\n');
      for (final m in [...spacing.allMatches(code), ...duration.allMatches(code)]) {
        final text = m[0]!.replaceAll(RegExp(r'\s+'), ' ').replaceAll('( ', '(').replaceAll(' )', ')').replaceAll(',)', ')');
        if (number.hasMatch(text)) found['$path|$text'] = (found['$path|$text'] ?? 0) + 1;
      }
    }
    return found;
  }

  test('no spacing, radius or duration literal in lib/ui (bar the listed exceptions)', () {
    final offenders = scan().entries.where((e) => e.value > (allowed[e.key]?.$1 ?? 0)).map((e) => e.key);
    expect(offenders, isEmpty, reason: 'use CcDims / CcMotion / CcTiming (or add a token):\n${offenders.join('\n')}');
  });

  test('the allowed literals really still exist', () {
    final found = scan();
    for (final e in allowed.entries) {
      expect(found[e.key] ?? 0, e.value.$1, reason: '${e.key} count changed: lower or drop the entry');
    }
  });
}
