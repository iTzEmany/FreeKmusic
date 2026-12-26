import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/radio_ops.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../shell/shell_nav.dart';
import 'add_station_dialog.dart';
import 'radio_genre_screen.dart';
import 'radio_region_sheet.dart';
import 'radio_sections.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/page_frame.dart';

/// Library → Radio: a search box, «Le mie radio», «Vicino a me» (country and
/// region chosen by hand), the genres and the most listened of the country.
class RadioScreen extends ConsumerStatefulWidget {
  const RadioScreen({super.key});

  @override
  ConsumerState<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends ConsumerState<RadioScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The saved stations are read again once a day, without waiting for it.
      unawaited(ref.read(radioOpsProvider).refreshSaved());
      // First visit: no region yet, so the sheet that asks for it opens by itself.
      if (ref.read(settingsProvider).radioRegion.isEmpty) {
        RadioRegionSheet.show(context);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final searching = _query.length >= 2;
    return Scaffold(
      appBar: CcAppBar(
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
      body: PageFrame(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  CcDims.margin,
                  CcDims.gap8,
                  CcDims.margin,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CcSearchField(
                      key: const ValueKey('radio-search'),
                      controller: _controller,
                      focusNode: _focus,
                      hint: l.radioSearchHint,
                      debounce: CcTiming.radioDebounce,
                      onQuery: (v) => setState(() => _query = v),
                    ),
                    if (searching)
                      const RadioOnlyCountryChip(),
                  ],
                ),
              ),
            ),
            ...radioDiscoverSlivers(
              query: _query,
              onGenre: (t) => ShellNav.open<void>(context, RadioGenreScreen(tag: t)),
              mine: true,
            ),
            SliverToBoxAdapter(child: SizedBox(height: 24 + context.dockInset)),
          ],
        ),
      ),
    );
  }
}
