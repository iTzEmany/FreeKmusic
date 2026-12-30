import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/home_sections.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/permission_providers.dart';
import '../../../providers/clock_provider.dart';
export '../../../providers/clock_provider.dart';
import '../../../providers/resume_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/activity_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/tab_header.dart';
import '../../../providers/folder_actions.dart';
import '../daylist/daylist_card.dart';
import 'home_blocks.dart';
import 'home_bottom_rows.dart';
import 'resume_rows.dart';
import 'audio_permission_banner.dart';

String _greeting(AppLocalizations l, int hour) =>
    switch (greetingForHour(hour)) {
      Greeting.morning => l.greetingMorning,
      Greeting.afternoon => l.greetingAfternoon,
      Greeting.evening => l.greetingEvening,
    };

/// What the left of the two columns needs to show the «shuffle everything»
/// title on one line and the three shortcuts uncut, in the user's language and
/// text size.
double _leftColumnNeed(BuildContext context, WidgetRef ref) {
  final theme = Theme.of(context).textTheme;
  final l = context.l10n;
  double width(String text, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width.ceilToDouble();
    painter.dispose();
    return w;
  }

  final tile = shortcutTexts(l, ref).fold(
    0.0,
    (w, s) => math.max(w, math.max(width(s.$1, theme.labelLarge), width(s.$2, theme.bodySmall))),
  );
  // Tile padding, the gaps between tiles and the page margins (LibraryShortcuts, ShuffleHero).
  return math.max(width(l.homeShuffleAll, theme.displaySmall), 3 * (tile + 2 * CcDims.gap6) + 2 * CcDims.gap8) +
      2 * CcDims.margin;
}

/// Home: shuffle everything, shortcuts, what to resume, the latest additions
/// as a fan and a few short lists. Sections without data stay hidden.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final trackCount = ref.watch(trackCountProvider).value ?? 0;
    final folders = ref.watch(foldersProvider).value;

    final header = TabHeader(
      _greeting(l, ref.read(clockProvider)().hour),
      actions: const [ActivityButton()],
    );

    if (trackCount == 0 && folders != null && folders.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              header,
              Expanded(
                child: EmptyState(
                  icon: Icons.library_music,
                  message: l.addMusicFolder,
                  actionLabel: l.addFolder,
                  onAction: () => addFolderAndScan(ref),
                  secondaryLabel: l.useDefaultFolder,
                  onSecondary: () => addDefaultFolderAndScan(ref),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      // bottom: false, the list scrolls under the dock and pads itself.
      body: SafeArea(
        bottom: false,
        child: PageFrame(child: LayoutBuilder(
          builder: (context, box) {
            // The window decides (as the shell does): at 1000 px the sidebar leaves < 840 px here.
            final wide =
                MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
            // Right column empty (nothing to resume, no daylist): the left takes all.
            final rightEmpty =
                ref.watch(resumeItemsProvider).isEmpty &&
                (ref.watch(daylistVisibleProvider)?.result.tooFew ?? true);
            const lead = [ShuffleHero(), ShortcutsRow()];
            // The columns go by the page's own room, not by the window. The left one
            // is 5 of 12, wider for longer texts, never more than half the page.
            final room = box.maxWidth - CcDims.gap32;
            final need = wide && !rightEmpty ? _leftColumnNeed(context, ref) : 0.0;
            final columns = wide && (rightEmpty || box.maxWidth >= CcDims.wideBreakpoint && need <= room / 2);
            return ListView(
              children: [
                header,
                if (!ref.watch(audioPermissionProvider))
                  const AudioPermissionBanner(),
                if (columns) ...[
                  // Desktop: 12 columns (5 + 7), then the shelves full width.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (rightEmpty)
                        const Expanded(child: Column(children: lead))
                      else ...[
                        SizedBox(
                          width: math.max(need, room * 5 / 12),
                          child: const Column(children: lead),
                        ),
                        const SizedBox(width: CcDims.gap32),
                        const Expanded(
                          child: Column(
                            children: [ResumeList(), DaylistCard()],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const NewReleasesBlock(wide: true),
                  const AddedLately(wide: true),
                ] else ...[
                  ...lead,
                  const ResumeList(),
                  NewReleasesBlock(wide: wide),
                  const DaylistCard(),
                  AddedLately(wide: wide),
                ],
                HomeBottomRows(wide: wide),
                const SizedBox(height: CcDims.gap24),
              ],
            );
          },
        )),
      ),
    );
  }
}
