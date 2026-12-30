import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/share/share_fragment.dart' show SharedFragment, encodeShareFragment, kSharePageUrl;
import '../../../data/db/app_database.dart' show Playlist;
import '../../../data/sync/track_meta.dart' show TrackMeta;
import '../../../l10n/l10n_ext.dart';
import '../../theme/cover_tint.dart' show pageTintFor, fallbackPageTint, pageLayer, mutedOnLayer;
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import '../../theme/colored_background.dart' show CoversBackground;

/// Where the full version of the app is (the web page's own button points here too).
const kReleasePageUrl = 'https://github.com/iTzEmany/FreeKmusic/releases/latest';

/// The share-page link of [f], rebuilt from the constant base address and the fragment (never taken from outside).
String sharedLinkOf(SharedFragment f) => '$kSharePageUrl#${encodeShareFragment(f)}';

/// Mockup text: Figtree at [size] and [weight] (the variable axis moves too, as `ccStyle` does).
TextStyle sharedText(BuildContext context, double size, int weight, {Color? color, double? height, double? spacing, bool tabular = false}) =>
    Theme.of(context).textTheme.bodyMedium!.copyWith(
      fontSize: size,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      fontVariations: [FontVariation.weight(weight.toDouble())],
      color: color,
      height: height,
      letterSpacing: spacing,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );

/// The 1 dp / 1.5 dp lines of a shared page (mockup `--line`).
Color sharedLine(BuildContext context) => pageLayer(context.cc, 2);

/// Wide window: the page follows the other collection pages (content at most 960 dp, D-721).
bool sharedWide(BuildContext context) => MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;

/// A page of a shared link: a plain bar (back, [title], [actions]) and the [slivers] under it. The page takes its
/// colour from [coverUrl]'s picture (the mockup's tint while it is unknown) and the notes, tiles and lines are
/// derived from it (mockup `--page`, `--l1`, `--l2`, `--line`).
class SharedPageScaffold extends ConsumerWidget {
  const SharedPageScaffold({super.key, required this.title, required this.slivers, this.actions = const [], this.coverUrl});

  final String title;
  final List<Widget> slivers;
  final List<Widget> actions;
  final String? coverUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = Theme.of(context);
    final plain = context.cc;
    final page = pageTintFor(context, ref, coverUrl) ?? fallbackPageTint(plain);
    final page0 = plain.copyWith(bg: page);
    final cc = page0.copyWith(surface1: pageLayer(page0, 0), surface2: pageLayer(page0, 1), textMuted: mutedOnLayer(page0, pageLayer(page0, 1)));
    Widget scroll = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          sliver: SliverMainAxisGroup(slivers: slivers),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 24 + context.dockInset)),
      ],
    );
    if (sharedWide(context)) {
      scroll = PageFrame.list(
        // the mockup's wide pages are centred, as the other desktop pages
        child: scroll,
      );
    }
    return Theme(
      data: base.copyWith(scaffoldBackgroundColor: page, extensions: [cc]),
      child: CoversBackground(active: true, child: Builder(
        builder: (context) => Scaffold(
          // In the column of the body; compact: the plain bar's title style.
          appBar: CcAppBar(
            contentWidth: CcDims.listWidth,
            compactTitle: true,
            surfaceTintColor: Colors.transparent,
            backgroundColor: page,
            titleWidget: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cc.textMuted),
            ),
            actions: actions,
          ),
          body: PageFrame(child: scroll),
        ),
      )),
    );
  }
}

/// A button of a shared page: at least 48 dp tall, round; [filled] is the main one. [onPressed] null = off,
/// and [whyOff] says why (tooltip and semantics hint).
class SharedPill extends StatelessWidget {
  const SharedPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = false,
    this.iconOnly = false,
    this.whyOff,
    this.pressed = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool filled, iconOnly, pressed;
  final String? whyOff;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final off = onPressed == null;
    // Mockup: the main button is text color on page color; the others are outlined, 14 dp wide padding.
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(CcDims.gap48, CcDims.gap48)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: filled ? CcDims.gap20 : CcDims.gap14)),
      foregroundColor: WidgetStatePropertyAll(off ? cc.textMuted : pressed ? cc.accentSoft : filled ? cc.bg : null),
      backgroundColor: off ? WidgetStatePropertyAll(cc.surface2) : (filled ? WidgetStatePropertyAll(cc.text) : null),
      side: filled || off ? null : WidgetStatePropertyAll(BorderSide(color: sharedLine(context), width: 1.5)),
    );
    final text = Text(label, textAlign: TextAlign.center);
    final Widget button = filled || off
        ? FilledButton(
            onPressed: onPressed,
            style: style,
            child: _content(icon, iconOnly ? null : text),
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: _content(icon, iconOnly ? null : text),
          );
    return Semantics(
      container: true,
      button: true,
      enabled: !off,
      selected: pressed,
      label: label,
      hint: off ? whyOff : null,
      excludeSemantics: true,
      onTap: onPressed,
      child: off && whyOff != null ? Tooltip(message: whyOff!, child: button) : button,
    );
  }

  static Widget _content(IconData? icon, Widget? text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) Icon(icon, size: 20),
      if (icon != null && text != null) const SizedBox(width: CcDims.gap8),
      ?(text == null ? null : Flexible(child: text)),
    ],
  );
}

/// The buttons of a page in one row: the first takes the free width (mockup flex 1.2). At big text sizes the row
/// would not fit, so the buttons wrap onto lines instead.
class SharedCtaRow extends StatelessWidget {
  const SharedCtaRow({super.key, required this.children, this.center = false});

  final List<Widget> children;
  final bool center;

  @override
  Widget build(BuildContext context) {
    // Wide window: buttons keep their own width (like the other collection pages), never one 900 dp Play.
    if (sharedWide(context) || MediaQuery.textScalerOf(context).scale(14) / 14 > 1.3) {
      return Wrap(
        spacing: CcDims.gap8,
        runSpacing: CcDims.gap8,
        alignment: center ? WrapAlignment.center : WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
    }
    return Row(
      children: [
        Expanded(child: children.first),
        for (final c in children.skip(1)) ...[const SizedBox(width: CcDims.gap8), c],
      ],
    );
  }
}

/// The note under the buttons: a bold [title], a [body], and optionally a «Riprova» style [action].
class SharedNote extends StatelessWidget {
  const SharedNote({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.warn = false,
    this.action,
    this.onAction,
    this.live = false,
    this.margin = const EdgeInsets.only(top: CcDims.gap10),
  });

  final IconData icon;
  final String title;
  final String? body, action;
  final bool warn, live;
  final VoidCallback? onAction;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final small = Theme.of(context).textTheme.bodyMedium!;
    return Semantics(
      container: true,
      liveRegion: live,
      child: Container(
        margin: margin,
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap10),
        decoration: BoxDecoration(
          color: warn ? cc.error.withValues(alpha: 0.12) : cc.surface1,
          borderRadius: BorderRadius.circular(CcDims.rCard),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 20, color: warn ? cc.error : cc.npSecondary),
            ),
            const SizedBox(width: CcDims.gap10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: title,
                          style: TextStyle(color: cc.text, fontWeight: FontWeight.w700),
                        ),
                        if (body != null) TextSpan(text: ' $body'),
                      ],
                    ),
                    style: small.copyWith(height: 1.4),
                  ),
                  if (action != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(minimumSize: const Size(CcDims.gap48, CcDims.gap48)),
                      child: Text(action!, style: const TextStyle(decoration: TextDecoration.underline)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What a received .m3u8 adds to the shared page (245.5): its name, where it came from ([from], may be null), and the
/// metadata of each row ([metas], one per row, null where the file has none). «Importa» replaces «Salva».
class SharedFileInfo {
  const SharedFileInfo({required this.fileName, required this.metas, required this.openPlaylist, this.from, this.totalRows});
  final String fileName;

  /// Opens the imported playlist's page (given by the caller: this page cannot import the player screens).
  final void Function(BuildContext, WidgetRef, Playlist) openPlaylist;
  final String? from;
  final List<TrackMeta?> metas;

  /// Rows the file holds, beyond the cap on the ones shown; null = as many as shown.
  final int? totalRows;

  /// Rows whose file carries lyrics (plain or synced).
  int get lyricsCount => metas.where((m) => (m?.lyricsPlain ?? '').isNotEmpty || (m?.lyricsSynced ?? '').isNotEmpty).length;
}

/// The chip over a received file's page (mockup `.fchip`): file icon, its name and where it came from.
class SharedFileChip extends StatelessWidget {
  const SharedFileChip({super.key, required this.name, this.from});
  final String name;

  /// The folder the file came from, if known.
  final String? from;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final fromText = from == null ? null : context.l10n.sharedFileFrom(from!);
    return Semantics(
      container: true,
      label: [name, ?fromText].join(', '),
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(top: CcDims.gap2, bottom: CcDims.gap8),
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap10),
        decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(Icons.description_outlined, size: 24, color: cc.isLight ? cc.accent : cc.accentSoft),
            const SizedBox(width: CcDims.gap10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: sharedText(context, 14, 700, color: cc.text, height: 1.3)),
                  if (fromText != null) Text(fromText, style: sharedText(context, 12.5, 400, color: cc.npSecondary, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
