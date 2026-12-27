import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/radio/radio_station.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/clock_provider.dart';
import '../../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../../providers/radio_providers.dart';
import '../../../services/radio/icy_title.dart';
import '../../theme/cover_tint.dart' show ringArcColor;
import '../../theme/tokens.dart';
import '../../widgets/radio_now.dart';
import '../../widgets/radio_song.dart';
import '../../widgets/station_disc.dart';
import '../radio/radio_actions.dart';
import '../radio/radio_labels.dart';
import '../radio/radio_station_sheet.dart' show openStationSite;

typedef _Link = ({bool connecting, DateTime? retryAt});

_Link _link(WidgetRef ref) => ref.watch(radioLinkProvider).value ?? (connecting: false, retryAt: null);

String _state(AppLocalizations l, _Link link) =>
    link.retryAt != null ? l.radioLost : (link.connecting ? l.radioConnecting : l.radioLive);

/// The station's disc in a full, still ring (dim while not live) with the state written under it:
/// it must not look like something loading.
class RadioCover extends ConsumerWidget {
  const RadioCover({super.key, required this.station, required this.size});

  final RadioStation station;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final link = _link(ref);
    final lost = link.retryAt != null;
    final live = !lost && !link.connecting;
    final page = Scaffold.maybeOf(context)?.widget.backgroundColor;
    final arc = ringArcColor(cc, page != null && page.a == 1 ? page : cc.bg);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _LiveRing(live ? arc : cc.text.withValues(alpha: 0.3)),
          ),
          Semantics(
            image: true,
            label: station.name,
            child: StationDisc(station: station, size: size - CcDims.gap16),
          ),
          Positioned(
            bottom: 0,
            child: Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap4),
                decoration: BoxDecoration(
                  color: lost ? cc.error : cc.surface2,
                  borderRadius: BorderRadius.circular(CcDims.rPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: CcDims.gap8,
                  children: [
                    Icon(Icons.circle, size: 8, color: lost ? cc.bg : cc.error),
                    Text(
                      _state(l, link),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: lost ? cc.bg : cc.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin ring open at the bottom, where the state sits.
class _LiveRing extends CustomPainter {
  const _LiveRing(this.color);

  final Color color;

  static const _gap = 50 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      (Offset.zero & size).deflate(1),
      math.pi / 2 + _gap / 2,
      2 * math.pi - _gap,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_LiveRing old) => old.color != color;
}

/// Station name, quality, website and heart: what belongs to the radio. [state]: where the cover
/// does not say it (large text, desktop window).
class RadioHeading extends ConsumerWidget {
  const RadioHeading({super.key, required this.station, required this.inset, this.state = false});

  final RadioStation station;
  final double inset;
  final bool state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final line = [if (state) _state(l, _link(ref)), radioQualityLine(station)].where((e) => e.isNotEmpty).join(', ');
    final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  station.name,
                  maxLines: large ? null : 2,
                  overflow: large ? null : TextOverflow.ellipsis,
                  style: theme.titleLarge,
                ),
                if (line.isNotEmpty) Text(line, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
              ],
            ),
          ),
        ),
        if (station.site.isNotEmpty)
          IconButton(
            tooltip: l.radioSite,
            icon: const Icon(Icons.public_rounded),
            onPressed: () => openStationSite(context, station.site),
          ),
        RadioHeartButton(station: station),
      ],
    );
  }
}

/// «In onda ora»: the song, with search and «+» (never the station's); or why there is none.
class RadioOnAirCard extends ConsumerWidget {
  const RadioOnAirCard({super.key, required this.station, required this.onAir});

  final RadioStation station;
  final String? onAir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final link = _link(ref);
    final retryAt = link.retryAt;
    final song = retryAt != null || link.connecting ? null : splitIcyTitle(onAir, station.name);
    final (label, message) = retryAt != null
        ? (l.radioLost, null)
        : link.connecting
        ? (l.radioWait, l.radioWaitHint)
        : song == null
        ? (l.radioSongOnAir, l.radioNoSong)
        : (l.radioOnAirNow, null);
    final music = ref.watch(searchHasMusicProvider);
    final body = theme.bodyLarge?.copyWith(color: cc.textMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
      child: Container(
        width: double.infinity,
        // The same height with and without a song: the controls do not jump.
        constraints: const BoxConstraints(minHeight: 108),
        padding: const EdgeInsetsDirectional.fromSTEB(CcDims.gap16, CcDims.gap12, CcDims.gap8, CcDims.gap4),
        decoration: BoxDecoration(
          color: cc.text.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(CcDims.rSheet),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.labelMedium?.copyWith(color: cc.accentText, fontWeight: FontWeight.w700)),
            if (retryAt != null)
              _Countdown(key: ValueKey(retryAt), until: retryAt)
            else if (message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: CcDims.gap12),
                child: Text(message, style: theme.bodyLarge),
              )
            else ...[
              Text(song!.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.titleMedium),
              Row(
                children: [
                  Expanded(child: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: body)),
                  // Lite has no online music: neither search nor «+».
                  if (music) ...[
                    IconButton(
                      key: const ValueKey('radio-search-song'),
                      tooltip: l.radioSearchSong,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => searchOnAir(context, ref, onAir!),
                    ),
                    RadioSongMark(key: ValueKey(song), song: song),
                  ] else
                    const SizedBox(height: CcDims.gap48),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The seconds left before the next attempt: the real ones, also when the player opens mid-wait.
class _Countdown extends ConsumerStatefulWidget {
  const _Countdown({super.key, required this.until});

  final DateTime until;

  @override
  ConsumerState<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<_Countdown> {
  late int _left;
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    final wait = widget.until.difference(ref.read(clockProvider)());
    _left = math.max(1, (wait.inMilliseconds / 1000).ceil());
    _tick = Timer.periodic(CcTiming.tick, (_) {
      if (_left > 1) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CcDims.gap12),
    child: Text(context.l10n.radioRetryIn(_left), style: Theme.of(context).textTheme.bodyLarge),
  );
}
