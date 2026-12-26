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

/// Home: shuffle everything, shortcuts, what to resume, the latest additions
/// as a fan and a few short lists. Sections without data stay hidden.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final trackCount = ref.watch(trackCountProvider).value ?? 0;
    final folders = ref.watch(foldersProvider).value;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap16,
        CcDims.gap4,
        CcDims.gap8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _greeting(l, ref.read(clockProvider)().hour),
              style: theme.headlineSmall,
            ),
          ),
          const ActivityButton(),
        ],
      ),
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
        child: LayoutBuilder(
          builder: (context, box) {
            // The window decides (as the shell does): at 1000 px the sidebar leaves < 840 px here.
            final wide =
                MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
            // Right column empty (nothing to resume, no daylist): the left takes all.
            final rightEmpty =
                ref.watch(resumeItemsProvider).isEmpty &&
                (ref.watch(daylistVisibleProvider)?.result.tooFew ?? true);
            const lead = [ShuffleHero(), ShortcutsRow()];
            return PageFrame(
              child: ListView(
                children: [
                  header,
                  if (!ref.watch(audioPermissionProvider))
                    const AudioPermissionBanner(),
                  if (wide) ...[
                    // Desktop: 12 columns (5 + 7), then the shelves full width.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: rightEmpty ? 1 : 5,
                          child: Column(
                            children: [ShuffleHero(), ShortcutsRow()],
                          ),
                        ),
                        if (!rightEmpty) ...const [
                          SizedBox(width: CcDims.gap32),
                          Expanded(
                            flex: 7,
                            child: Column(
                              children: [ResumeList(wide: true), DaylistCard()],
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
                    const NewReleasesBlock(),
                    const DaylistCard(),
                    const AddedLately(),
                  ],
                  HomeBottomRows(wide: wide),
                  const SizedBox(height: CcDims.gap24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
