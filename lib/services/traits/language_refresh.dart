import '../../core/app_log.dart';
import '../../data/repositories/track_traits_repository.dart';

/// ISO 639-1 codes of a text; null = unknown / no second language.
typedef TextLanguages = ({String? main, String? second});

typedef DetectLanguages = Future<TextLanguages> Function(String text);

// LRC times ([mm:ss.xx], word times <mm:ss.xx>) and header lines; line breaks stay, the second language counts lines.
final _lrc = RegExp(
  r'\[\d+:\d+(?:[.:]\d+)?\]|<\d+:\d+(?:[.:]\d+)?>|^[ \t]*\[(?:ar|ti|al|au|by|offset|length|re|ve|la|id|tool):[^\]\n]*\]',
  multiLine: true,
  caseSensitive: false,
);

String stripLrc(String text) => text.replaceAll(_lrc, '');

/// Reads again the languages of every changed text, block by block. Returns how many songs were written. A
/// failing [prepare] leaves every text stale.
Future<int> refreshLanguages(
  TrackTraitsRepository repository,
  DetectLanguages detect, {
  Future<void> Function()? prepare,
  bool Function()? cancelled,
}) async {
  await prepare?.call();
  var n = 0;
  while (!(cancelled?.call() ?? false)) {
    final block = await repository.staleTexts();
    if (block.isEmpty) break;
    final out = <int, TextLanguages>{};
    for (final t in block) {
      if (cancelled?.call() ?? false) return n;
      final text = stripLrc(t.text).trim();
      TextLanguages found = (main: null, second: null);
      try {
        if (text.isNotEmpty) found = await detect(text);
      } on Object catch (e, st) {
        // Saved as unknown: left stale it would be handed out again for ever.
        AppLog.w('language of song ${t.id} not read', e, st);
      }
      out[t.id] = found;
    }
    await repository.saveLanguages(out);
    n += out.length;
  }
  return n;
}
