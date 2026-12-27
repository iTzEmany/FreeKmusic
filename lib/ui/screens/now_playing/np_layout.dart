part of 'now_playing_controls.dart';

// The lyrics edge: what shows of it, and the room the player leaves above for its 48 dp target.
const npEdgeVisible = 26.0;
const npEdgeReserve = 22.0;

/// The player top to bottom, the same for every [NpSource]: [header], [cover]
/// (an [Expanded]), [info], seek row, controls, [status], bottom row, [footer].
class NpPlayerColumn extends StatelessWidget {
  const NpPlayerColumn({
    super.key,
    required this.source,
    required this.header,
    required this.cover,
    required this.info,
    required this.seek,
    required this.onQueue,
    this.status,
    required this.footer,
    this.scrollInfo = false,
  });

  /// Large text on an episode: the cover goes and [info] with the seek row
  /// scrolls, while the controls stay put.
  final bool scrollInfo;

  final NpSource source;
  final Widget header, cover, seek;
  final List<Widget> info;
  final Widget? status;
  final Widget footer;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
    child: Column(
      children: [
        header,
        if (scrollInfo)
          Expanded(
            child: SingleChildScrollView(child: Column(children: [...info, seek])),
          )
        else ...[
          cover,
          const SizedBox(height: CcDims.gap16),
          ...info,
          seek,
        ],
        const SizedBox(height: CcDims.gap8),
        NpControls(source: source),
        ?status,
        NpBottomRow(source: source, onQueue: onQueue),
        footer,
      ],
    ),
  );
}

/// The phone page: [player] over the whole screen and, with [edge], the top of
/// the lyrics sheet peeking under it (F-710, F-1573): the cover gives up its
/// 26 dp. Where the controls do not fit in [minHeight], the edge is wholly below
/// the fold and the page scrolls (landscape, small screens, big text).
class NpPhoneBody extends StatelessWidget {
  const NpPhoneBody({super.key, required this.player, required this.minHeight, this.edge});

  final Widget player;
  final double minHeight;
  final Widget? edge;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final edge = this.edge;
      final peek = edge != null && c.maxHeight >= minHeight;
      final height = peek
          ? c.maxHeight - npEdgeVisible
          : (c.maxHeight > minHeight ? c.maxHeight : minHeight);
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: edge == null
                ? SizedBox(height: height, child: player)
                : SizedBox(
                    height: height + npEdgeVisible,
                    child: Stack(
                      children: [
                        Positioned(top: 0, left: 0, right: 0, height: height, child: player),
                        Positioned(left: 0, right: 0, bottom: 0, child: edge),
                      ],
                    ),
                  ),
          ),
        ],
      );
    },
  );
}

/// The top of the «Testo» sheet showing under the player: a tap or a drag up opens it.
class LyricsEdge extends StatefulWidget {
  const LyricsEdge({super.key, required this.onOpen, this.label});

  final VoidCallback onOpen;

  /// What a screen reader calls it; null: the lyrics.
  final String? label;

  @override
  State<LyricsEdge> createState() => _LyricsEdgeState();
}

class _LyricsEdgeState extends State<LyricsEdge> {
  double _moved = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: widget.label ?? l.lyricsEditorTitle,
        hint: l.lyricsEdgeHint,
        child: GestureDetector(
          onVerticalDragStart: (_) => _moved = 0,
          onVerticalDragUpdate: (d) => _moved += d.delta.dy,
          onVerticalDragEnd: (d) {
            if (_moved < 0 || (d.primaryVelocity ?? 0) < 0) widget.onOpen();
          },
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onOpen,
              child: SizedBox(
                height: npEdgeVisible + npEdgeReserve,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(CcDims.gap8, npEdgeReserve, CcDims.gap8, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cc.surface1,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(CcDims.rSheet)),
                    ),
                    child: Center(
                      child: Container(
                        width: CcDims.gap32,
                        height: CcDims.gap4,
                        decoration: BoxDecoration(
                          color: cc.textMuted,
                          borderRadius: BorderRadius.circular(CcDims.rBar),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
