import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/radio_ops.dart';
import '../../../providers/radio_providers.dart';
import '../../shell/shazam_share.dart' show openSearchWith;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/offline_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/sort_bar.dart';
import 'add_station_dialog.dart';
import 'radio_saved_list.dart';
import '../settings/log_export_tile.dart' show exportDiagnostics;

/// Library → Radio: only the saved stations (discovery lives in Search). Opening
/// it reads the saved ones again, once a day; it asks nothing else to the network.
class RadioScreen extends ConsumerStatefulWidget {
  const RadioScreen({super.key});

  @override
  ConsumerState<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends ConsumerState<RadioScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The saved stations are read again once a day, without waiting for it.
      if (mounted) unawaited(ref.read(radioOpsProvider).refreshSaved());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  Widget _fill(Widget child) => SliverFillRemaining(hasScrollBody: false, child: child);

  Widget _empty() {
    final l = context.l10n;
    return EmptyState(
      icon: Icons.radio_rounded,
      message: l.radioSavedEmpty,
      help: l.radioSavedEmptyHelp,
      actionLabel: l.radioSavedSearch,
      onAction: () => ShellNav.showSearch(context, ref, section: SearchSection.radio),
      secondaryLabel: l.radioAddAddress,
      onSecondary: () => AddStationDialog.show(context),
    );
  }

  List<Widget> _content(List<SavedRadio> saved) {
    final l = context.l10n;
    // With a text typed the field stays, also once the last station is gone.
    if (saved.isEmpty && _query.isEmpty) return [_fill(_empty())];
    final sort = ref.watch(listSortProvider(ListScreen.radios));
    final shown = sortRadios(filterByText(saved, _query, (SavedRadio r) => [r.name]), sort);
    return [
      PageSearchSliver(
        child: PageSearchBar(
          controller: _search,
          hint: l.radioSavedSearch,
          onQuery: (q) => setState(() => _query = q),
        ),
      ),
      ...clipUnderPinned([
        if (saved.isEmpty)
          SliverToBoxAdapter(child: _empty())
        else if (shown.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              message: l.radioSavedNoneMatch(_query),
              help: l.radioSavedNoneMatchHelp,
              actionLabel: l.radioSearchInSearch(_query),
              onAction: () => openSearchWith(context, ref, _query, section: SearchSection.radio),
              secondaryLabel: l.clearSearch,
              onSecondary: _clearSearch,
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: SortBar(
              countLabel: l.radiosCount(shown.length),
              screen: ListScreen.radios,
              sort: sort,
              onChanged: ref.read(listSortProvider(ListScreen.radios).notifier).set,
            ),
          ),
          SavedRadioList(
            stations: shown,
            // Moving rows means something only in the user's own order, all of it in view.
            reorderable: sort.key == SortKey.personal && _query.isEmpty,
          ),
        ],
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final saved = ref.watch(savedRadiosProvider);
    final rows = saved.value;
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: CcDims.listWidth,
        title: l.radioTitle,
        actions: [
          IconButton(
            key: const ValueKey('radio-add-address'),
            tooltip: l.radioAddAddress,
            icon: const Icon(Icons.add_link_rounded),
            onPressed: () => AddStationDialog.show(context),
          ),
        ],
      ),
      body: PageFrame.list(
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: OfflineRow()),
            if (rows != null)
              ..._content(rows)
            else if (saved.hasError)
              _fill(
                LoadError(
                  saved.error!,
                  saved.stackTrace!,
                  message: l.radioSavedLoadFailed,
                  help: l.logReadFailedHelp,
                  icon: Icons.error_outline_rounded,
                  onRetry: () => ref.invalidate(savedRadiosProvider),
                  secondaryLabel: kDebugMode ? null : l.exportLog,
                  onSecondary: () => exportDiagnostics(context, ref),
                ),
              )
            else
              _fill(const SizedBox(height: CcDims.shortViewport, child: RowsLoading())),
            SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
          ],
        ),
      ),
    );
  }
}
