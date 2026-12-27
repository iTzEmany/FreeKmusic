import 'package:material_ui/material_ui.dart';

import '../../core/radio/radio_station.dart';
import '../theme/tokens.dart';

/// From this size a station without a logo shows its whole name, not an initial.
const _nameFrom = 120.0;

/// A station's logo on a round (or, [circle] false, square) disc. A transparent logo sits on a
/// light ground in every theme; without one the disc carries the station's name.
class StationDisc extends StatelessWidget {
  const StationDisc({super.key, required this.station, required this.size, this.circle = true});

  final RadioStation station;
  final double size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final plain = _Plain(station: station, size: size);
    final url = station.faviconUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(circle ? size / 2 : CcDims.rSheet),
      child: SizedBox.square(
        dimension: size,
        child: url.isEmpty
            ? plain
            : Image.network(
                url,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                fit: BoxFit.cover,
                // The picture alone, never over the name: it would show through a transparent logo.
                frameBuilder: (_, image, frame, loadedAtOnce) =>
                    frame == null && !loadedAtOnce ? plain : ColoredBox(color: ccLogoGround, child: image),
                errorBuilder: (_, _, _) => plain,
              ),
      ),
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain({required this.station, required this.size});

  final RadioStation station;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final name = station.name.trim();
    final whole = size >= _nameFrom;
    final inset = size * 0.14;
    return ColoredBox(
      color: cc.surface3,
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: ExcludeSemantics(
          // The picture's size does not follow the text scale: the name is written below it too.
          child: MediaQuery.withNoTextScaling(
            child: !whole
                ? Center(
                    child: Text(
                      name.isEmpty ? '' : String.fromCharCode(name.runes.first).toUpperCase(),
                      style: theme.titleSmall!.sized(size * 0.36).copyWith(color: cc.textMuted),
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: CcDims.gap8,
                    children: [
                      Icon(Icons.radio_rounded, size: size * 0.18, color: cc.text),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.titleLarge!.sized(size * 0.1).copyWith(color: cc.text),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
