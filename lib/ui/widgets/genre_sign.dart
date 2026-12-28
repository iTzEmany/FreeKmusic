import 'package:material_ui/material_ui.dart';

import 'genre_sign_paths.dart';

/// The sign of a genre tile (270.19), by the tag its grid uses: chart genre id, radio tag or Apple podcast
/// genre id. A drawing of ours, a glyph of the icon font, or the number of a decade.
sealed class GenreSign {
  const GenreSign();
}

class GenreGlyph extends GenreSign {
  const GenreGlyph(this.icon);
  final IconData icon;
}

class GenreDrawing extends GenreSign {
  const GenreDrawing(this.path);

  /// On a 24 x 24 grid, stroked.
  final Path Function() path;
}

class GenreNumber extends GenreSign {
  const GenreNumber(this.text);
  final String text;
}

const kNeutralGenreSign = GenreGlyph(Icons.category_outlined);

const _news = GenreGlyph(Icons.newspaper_rounded), _sport = GenreGlyph(Icons.sports_soccer_rounded);
const _science = GenreGlyph(Icons.science_outlined), _health = GenreGlyph(Icons.monitor_heart_outlined);
const _state = GenreGlyph(Icons.account_balance_outlined);

const _signs = <String, GenreSign>{
  // Top 20 and radio.
  'pop': GenreDrawing(popSign),
  'rap': GenreDrawing(micSign),
  'rock': GenreDrawing(guitarSign),
  'classic rock': GenreDrawing(ampSign),
  'jazz': GenreDrawing(saxSign),
  'blues': GenreDrawing(harmonicaSign),
  'classical': GenreDrawing(clefSign),
  'dance': GenreDrawing(deckSign),
  'electronic': GenreGlyph(Icons.graphic_eq_rounded),
  'house': GenreGlyph(Icons.speaker_outlined),
  'hip hop': GenreDrawing(boomboxSign),
  'rnb': GenreDrawing(soulSign),
  'soul': GenreDrawing(soulSign),
  'latin': GenreDrawing(maracasSign),
  'italian': GenreDrawing(italySign),
  'indie': GenreDrawing(tapeSign),
  'metal': GenreDrawing(hornsSign),
  'country': GenreDrawing(hatSign),
  'reggae': GenreDrawing(drumSign),
  'lo-fi': GenreGlyph(Icons.headphones_outlined),
  'chillout': GenreGlyph(Icons.bedtime_outlined),
  '60s': GenreNumber('60'),
  '70s': GenreNumber('70'),
  '80s': GenreNumber('80'),
  '90s': GenreNumber('90'),
  'oldies': GenreGlyph(Icons.radio_outlined),
  'news': _news,
  'talk': GenreGlyph(Icons.forum_outlined),
  'sports': _sport,
  // Apple podcast categories (old and new ids).
  '1301': GenreGlyph(Icons.palette_outlined),
  '1303': GenreGlyph(Icons.theater_comedy_outlined),
  '1304': GenreGlyph(Icons.school_outlined),
  '1305': GenreGlyph(Icons.child_care_rounded),
  '1307': _health,
  '1512': _health,
  '1309': GenreGlyph(Icons.movie_outlined),
  '1310': GenreGlyph(Icons.music_note_outlined),
  '1311': _news,
  '1489': _news,
  '1314': GenreGlyph(Icons.self_improvement_rounded),
  '1315': _science,
  '1533': _science,
  '1316': _sport,
  '1545': _sport,
  '1318': GenreGlyph(Icons.memory_rounded),
  '1321': GenreGlyph(Icons.trending_up_rounded),
  '1324': GenreGlyph(Icons.groups_outlined),
  '1325': _state,
  '1511': _state,
  '1483': GenreGlyph(Icons.auto_stories_outlined),
  '1487': GenreGlyph(Icons.history_edu_rounded),
  '1488': GenreGlyph(Icons.fingerprint_rounded),
  '1502': GenreGlyph(Icons.extension_outlined),
};

GenreSign genreSignOf(String tag) => _signs[tag] ?? kNeutralGenreSign;

/// The sign of a big genre of the library (ids of `genre_table.dart`; null: without genre).
GenreSign bigGenreSign(String? id) => switch (id) {
  null => const GenreDrawing(noGenreSign),
  'pop' => const GenreDrawing(popSign),
  'hiphop' => const GenreDrawing(boomboxSign),
  'rock' => const GenreDrawing(guitarSign),
  'metal' => const GenreDrawing(hornsSign),
  'electronic' => const GenreGlyph(Icons.graphic_eq_rounded),
  'rnb' => const GenreDrawing(soulSign),
  'cantautori' => const GenreDrawing(italySign),
  'italian' => const GenreDrawing(mandolinSign),
  'latin' => const GenreDrawing(maracasSign),
  'reggae' => const GenreDrawing(drumSign),
  'jazz' => const GenreDrawing(saxSign),
  'blues' => const GenreDrawing(harmonicaSign),
  'classical' => const GenreDrawing(clefSign),
  'soundtrack' => const GenreDrawing(clapperSign),
  'folk' => const GenreDrawing(hatSign),
  'religious' => const GenreDrawing(candleSign),
  'kids' => const GenreDrawing(balloonSign),
  _ => kNeutralGenreSign,
};

/// [sign] in a [size] square, in [color]. Decoration: the tile's label says the genre.
class GenreSignView extends StatelessWidget {
  const GenreSignView(this.sign, {super.key, required this.size, required this.color});

  final GenreSign sign;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: switch (sign) {
        GenreGlyph(:final icon) => Icon(icon, size: size, color: color),
        GenreDrawing(:final path) => CustomPaint(painter: GenreSignPainter(path, color)),
        GenreNumber(:final text) => FittedBox(
          child: Text(
            text,
            textScaler: TextScaler.noScaling,
            style: TextStyle(color: color, fontWeight: FontWeight.w800, letterSpacing: -1),
          ),
        ),
      },
    ),
  );
}

/// The same stroke for every drawing, 1.8 of the 24 grid.
class GenreSignPainter extends CustomPainter {
  const GenreSignPainter(this.path, this.color);

  static const stroke = 1.8;

  final Path Function() path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 24);
    canvas.drawPath(
      path(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(GenreSignPainter old) => old.path != path || old.color != color;
}
