import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Phone: a 200 cover above name, meta, genres and actions, all centred. Wide: the cover at the side, the actions
/// under the text (D-721). Shared by the local and online pages.
class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    this.cover,
    required this.name,
    this.subtitle,
    this.meta,
    this.extra,
    this.actions = const [],
  });

  /// Builds the cover at the given size; null lays out the text only.
  final Widget Function(double size)? cover;
  final String name;

  /// A line under the name (e.g. the artist link).
  final Widget? subtitle;
  final String? meta;

  /// Genre…, under [meta].
  final String? extra;
  final List<Widget> actions;

  static const _coverSize = 200.0;

  /// Scroll offset at which the big name is under the pinned bar; wide, it sits low beside the cover.
  static double titleThreshold(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint ? 128 : _coverSize + CcDims.gap48;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= CcDims.wideBreakpoint;
    final size = wide ? _coverSize : (width - 2 * CcDims.margin).clamp(0.0, _coverSize);
    final align = wide ? TextAlign.start : TextAlign.center;
    final cross = wide ? CrossAxisAlignment.start : CrossAxisAlignment.center;
    final muted = theme.bodyMedium?.copyWith(color: cc.textMuted);
    final coverBox = cover == null
        ? null
        : KeyedSubtree(key: const ValueKey('collection-cover'), child: cover!(size));
    final actionRow = Wrap(
      // 4 dp on the phone: Play, Casuale, Scarica, cuore, Condividi and ⋮ fit one row at 360 dp.
      spacing: wide ? CcDims.gap8 : CcDims.gap4,
      runSpacing: CcDims.gap8,
      alignment: wide ? WrapAlignment.start : WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: actions,
    );
    final info = Column(
      crossAxisAlignment: cross,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Beside the cover a second line already asks for the smaller font (F-1917).
        _FittedName(name, wide ? theme.displaySmall! : theme.headlineSmall!, align: align, fullSizeLines: wide ? 1 : 2),
        if (subtitle != null) ...[
          const SizedBox(height: CcDims.gap6),
          DefaultTextStyle.merge(
            style: theme.bodyLarge?.copyWith(color: cc.textMuted),
            textAlign: align,
            child: subtitle!,
          ),
        ],
        if (meta != null) ...[
          const SizedBox(height: CcDims.gap4),
          Text(meta!, textAlign: align, style: muted),
        ],
        if (extra != null) ...[
          const SizedBox(height: CcDims.gap4),
          Text(extra!, textAlign: align, style: muted),
        ],
        if (wide && coverBox != null && actions.isNotEmpty) ...[
          const SizedBox(height: CcDims.gap8),
          actionRow,
        ],
      ],
    );
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? CcDims.listWidth : double.infinity),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap12),
          child: Column(
            crossAxisAlignment: cross,
            children: [
              if (wide && coverBox != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    coverBox,
                    const SizedBox(width: CcDims.gap24),
                    Expanded(child: info),
                  ],
                )
              else ...[
                if (coverBox != null) ...[coverBox, const SizedBox(height: CcDims.gap12)],
                SizedBox(width: double.infinity, child: info),
              ],
              if (actions.isNotEmpty && !(wide && coverBox != null)) ...[
                const SizedBox(height: CcDims.gap16),
                actionRow,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The collection name: the font shrinks when it needs more than [fullSizeLines] lines, and further (down to half)
/// when its longest word does not fit the width, so no word is broken in two.
class _FittedName extends StatelessWidget {
  const _FittedName(this.name, this.style, {required this.align, required this.fullSizeLines});

  final String name;
  final TextStyle style;
  final TextAlign align;
  final int fullSizeLines;

  /// The mockup's long title: 19 against 24.
  static const _long = 0.8;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        TextPainter paint(String text) => TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: dir,
          textScaler: scaler,
        );
        var longest = 0.0;
        for (final word in name.split(RegExp(r'\s+'))) {
          if (word.isEmpty) continue;
          final p = paint(word)..layout();
          if (p.width > longest) longest = p.width;
          p.dispose();
        }
        var k = longest > box.maxWidth && longest > 0 ? (box.maxWidth / longest).clamp(0.5, 1.0) : 1.0;
        final whole = paint(name)..layout(maxWidth: box.maxWidth);
        if (whole.computeLineMetrics().length > fullSizeLines && k > _long) k = _long;
        whole.dispose();
        return Text(
          name,
          key: const ValueKey('collection-name'),
          textAlign: align,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: k < 1 ? style.sized(style.fontSize! * k) : style,
        );
      },
    );
  }
}

/// The artist under an album's name: a 48 dp link with a chevron; plain text when there is no page ([onTap] null).
class ArtistPageLink extends StatelessWidget {
  const ArtistPageLink({super.key, required this.name, this.onTap});

  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    if (onTap == null) return Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: style);
    final color = context.cc.accentSoft;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: style?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                    decoration: TextDecoration.underline,
                    decorationColor: color,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pinned bar's title that fades in once the header's name has scrolled away. Hidden it has no semantics node,
/// so TalkBack reads the name once. Not [enabled]: a plain title and no controller.
class TitleOnScroll extends StatefulWidget {
  const TitleOnScroll({super.key, this.enabled = true, required this.title, required this.builder});

  final bool enabled;
  final String title;

  /// [scroll] goes on the page's scroll view, [title] in its bar.
  final Widget Function(ScrollController? scroll, Widget title) builder;

  @override
  State<TitleOnScroll> createState() => _TitleOnScrollState();
}

class _TitleOnScrollState extends State<TitleOnScroll> {
  final _scroll = ScrollController();
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.offset > CollectionHeader.titleThreshold(context);
      if (show != _show) setState(() => _show = show);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (!widget.enabled) return widget.builder(null, text);
    return widget.builder(
      _scroll,
      AnimatedOpacity(duration: ccDuration(context, CcMotion.press), opacity: _show ? 1 : 0, child: text),
    );
  }
}
