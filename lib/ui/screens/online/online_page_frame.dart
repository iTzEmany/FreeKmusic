import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/ui_providers.dart' show listenReload;
import '../../../core/online/yt_types.dart';
import '../../theme/tokens.dart';
import '../../widgets/activity_button.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/collection_page_header.dart' show TitleOnScroll;
import '../../widgets/page_frame.dart';
import 'online_selection_scope.dart';
import 'online_song_row.dart';
import '../../widgets/action_catalog.dart';
import '../../../providers/library_add_providers.dart';

/// The frame of every online page (artist, album, long song list): a pinned
/// bar with the activity button, the page's [slivers], the selection bar with
/// «Scarica» while songs are picked.
class OnlinePageFrame extends ConsumerWidget {
  const OnlinePageFrame({
    super.key,
    required this.title,
    required this.slivers,
    this.selectionKey,
    this.pickable = const [],
    this.onRefresh,
    this.actions = const [],
    this.titleOnScroll = false,
  });

  /// Shown in the pinned bar.
  final String title;
  final List<Widget> slivers;

  /// The pick list of the page (`ytm-artist:<id>`); null = songs not pickable.
  /// The songs are ids `0…` of [pickable], in the order shown.
  final String? selectionKey;
  final List<YtResult> pickable;

  /// Pull down to ask again.
  final Future<void> Function()? onRefresh;

  /// Extra buttons of the bar, before the activity button.
  final List<Widget> actions;

  /// The page starts with a `CollectionHeader`: the bar's title shows only once its name has scrolled away.
  final bool titleOnScroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final key = selectionKey;
    listenReload(context, ref, onRefresh); // F5
    Widget view(ScrollController? controller, Widget barTitle) => CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          surfaceTintColor: Colors.transparent,
          title: barTitle,
          actions: [
            ...actions,
            const ActivityButton(),
            const SizedBox(width: CcDims.gap8),
          ],
        ),
        ...clipUnderPinned([
          ...slivers,
          SliverToBoxAdapter(child: SizedBox(height: 24 + context.dockInset)),
        ]),
      ],
    );
    final scroll = TitleOnScroll(enabled: titleOnScroll, title: title, builder: view);
    final body = PageFrame(
      child: onRefresh == null
          ? scroll
          // The spinner starts under the pinned bar, not behind the status bar.
          : RefreshIndicator(
              onRefresh: onRefresh!,
              edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
              child: scroll,
            ),
    );
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: key == null
                ? body
                : OnlineSelectionScope(
                    selectionKey: key,
                    overlay: true,
                    ids: [for (var i = 0; i < pickable.length; i++) i],
                    actions: (picked) => [
                      IconButton(
                        tooltip: ref.read(libraryAdderProvider).streaming ? CatalogAction.library.label(l) : l.ytDownload,
                        icon: Icon((ref.read(libraryAdderProvider).streaming ? CatalogAction.library : CatalogAction.download).icon),
                        onPressed: () {
                          startOnlineDownloads(context, ref, [
                            for (final i in picked.orderedIds)
                              if (i < pickable.length) pickable[i],
                          ]);
                          ref.read(selectionProvider(key).notifier).clear();
                        },
                      ),
                    ],
                    child: body,
                  ),
          ),
        ],
      ),
    );
  }
}
