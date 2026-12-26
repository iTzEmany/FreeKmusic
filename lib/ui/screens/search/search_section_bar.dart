import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';

/// The wide section buttons of Search (mockup `.seg3`), the picked one filled.
/// Side by side, or in a column when a label would not fit (large text).
class SearchSectionBar extends StatelessWidget {
  const SearchSectionBar({super.key, required this.sections, required this.selected, required this.onSelect});

  final List<SearchSection> sections;
  final SearchSection selected;
  final ValueChanged<SearchSection> onSelect;

  static const _icon = 18.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w700);
    final (names, icons) = (
      {SearchSection.music: l.smartGroupMusic, SearchSection.podcast: l.podcastsTitle, SearchSection.radio: l.radioTitle},
      const {SearchSection.music: Icons.music_note_rounded, SearchSection.podcast: Icons.mic_none_rounded, SearchSection.radio: Icons.radio_rounded},
    );

    Widget button(SearchSection s) {
      final on = s == selected;
      final fg = on ? cc.bg : cc.textMuted;
      const radius = BorderRadius.all(Radius.circular(CcDims.rGrid));
      // «Musica, Scheda 1 di 3», plus «selezionato» from the flag.
      final position = MaterialLocalizations.of(context).tabLabel(tabIndex: sections.indexOf(s) + 1, tabCount: sections.length);
      return Semantics(
        button: true,
        selected: on,
        label: '${names[s]}, $position',
        excludeSemantics: true,
        onTap: () => onSelect(s),
        child: FocusRing(
          radius: radius,
          child: Material(
            color: on ? cc.text : Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              key: ValueKey('search-section-${s.name}'),
              borderRadius: radius,
              onTap: () => onSelect(s),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: CcDims.gap48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap4, vertical: CcDims.gap8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icons[s], size: _icon, color: fg),
                      const SizedBox(width: CcDims.gap6),
                      Flexible(child: Text(names[s]!, textAlign: TextAlign.center, style: style.copyWith(color: fg))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap4),
      child: Semantics(
        container: true,
        label: l.navSearch,
        child: DecoratedBox(
          decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rCard)),
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap4),
            child: LayoutBuilder(
              builder: (context, box) {
                final each = (box.maxWidth - CcDims.gap4 * (sections.length - 1)) / sections.length;
                final room = each - _icon - CcDims.gap6 - CcDims.gap4 * 2;
                final column = sections.any((s) => _width(context, names[s]!, style) > room);
                return Flex(
                  direction: column ? Axis.vertical : Axis.horizontal,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: column ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                  spacing: CcDims.gap4,
                  children: [for (final s in sections) column ? button(s) : Expanded(child: button(s))],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  double _width(BuildContext context, String text, TextStyle style) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }
}

/// The top of a section: the buttons above [field], or beside it on a wide page.
class SearchHead extends StatelessWidget {
  const SearchHead({super.key, required this.bar, required this.oneRow, required this.field, this.closed = false});

  /// The buttons, only on the section on screen (one instance moves with it).
  final Widget? bar;
  final bool oneRow;
  final Widget field;

  /// The buttons step aside while a search is typed (not when they share the row).
  final bool closed;

  @override
  Widget build(BuildContext context) {
    if (oneRow) {
      return Row(
        children: [
          SizedBox(width: CcDims.searchSwitch, child: bar),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: CcDims.searchField), child: field),
            ),
          ),
        ],
      );
    }
    final d = ccDuration(context, CcMotion.enter);
    final slot = SizedBox(width: double.infinity, child: closed ? null : bar);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // AnimatedSize cannot take a zero duration: with reduced motion it is not there.
        if (d == Duration.zero) slot else AnimatedSize(duration: d, curve: CcMotion.curveIn, alignment: Alignment.topCenter, child: slot),
        field,
      ],
    );
  }
}
