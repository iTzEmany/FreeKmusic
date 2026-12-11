import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../theme/tokens.dart';
import '../../core/audio_format.dart' show isLosslessFormat;

/// Quality text per docs/04 §8; never invents missing values.
String qualityLabel(Track t) {
  final fmt = t.format.toUpperCase();
  if (isLosslessFormat(t.format)) {
    final parts = <String>[];
    if (t.bitDepth != null) parts.add('${t.bitDepth} bit');
    if (t.sampleRateHz != null) {
      final khz = t.sampleRateHz! / 1000;
      final text = khz == khz.roundToDouble()
          ? khz.toStringAsFixed(0)
          : khz.toStringAsFixed(1);
      parts.add('$text kHz');
    }
    return parts.isEmpty ? fmt : '$fmt, ${parts.join(' / ')}';
  }
  return t.bitrateKbps == null ? fmt : '$fmt, ${t.bitrateKbps} kbps';
}

bool isHiRes(Track t) =>
    (t.bitDepth ?? 0) >= 24 || (t.sampleRateHz ?? 0) > 48000;

/// Small lilac tag: «Hi-Res · FLAC • 24 bit / 96 kHz» or just the format line.
class QualityTag extends StatelessWidget {
  const QualityTag(this.track, {super.key});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final text = isHiRes(track)
        ? 'Hi-Res, ${qualityLabel(track)}'
        : qualityLabel(track);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cc.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(CcDims.rList),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap6, vertical: CcDims.gap2),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: cc.accentSoft),
        ),
      ),
    );
  }
}
