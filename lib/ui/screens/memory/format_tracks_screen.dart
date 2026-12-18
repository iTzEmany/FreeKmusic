import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart' show trackSearchFields;
import '../../../providers/memory_format_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/app_theme.dart' show trackRowExtentOf;
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';

/// «MP3»; «Formato sconosciuto» for the tracks with no format.
String formatLabel(AppLocalizations l, String format) =>
    format.isEmpty ? l.memoryFormatUnknown : format.toUpperCase();

/// Memoria → a format: its music (hidden tracks included, like the Memoria
/// row), the biggest first, with search, selection and play.
class FormatTracksScreen extends ConsumerStatefulWidget {
  const FormatTracksScreen({super.key, required this.format});

  /// Lower-case format name, as the Memoria row groups it.
  final String format;

  @override
  ConsumerState<FormatTracksScreen> createState() => _FormatTracksScreenState();
}

class _FormatTracksScreenState extends ConsumerState<FormatTracksScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final format = widget.format.toLowerCase();
    final key = SelectionKey.formatOf(format);
    final tracks = ref.watch(memoryFormatTracksProvider(format));
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctrl = ref.read(playerControllerProvider);
    final all = tracks.value ?? const <Track>[];
    final shown = filterByText(all, _query, trackSearchFields);
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in shown) t.id],
    );
    final extent = trackRowExtentOf(context, compact);
    final title = tracks.hasValue
        ? l.memoryFormatTitle(formatLabel(l, format), all.length)
        : formatLabel(l, format);
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: Scaffold(
        appBar: SelectableAppBar(
          listKey: key,
          tracks: shown,
          normal: CcAppBar(title: title),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: AsyncBody(
              value: tracks,
              onRetry: () => ref.invalidate(memoryFormatTracksProvider(format)),
              data: (list) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      CcDims.margin,
                      CcDims.gap8,
                      CcDims.margin,
                      CcDims.gap8,
                    ),
                    child: CcSearchField(
                      controller: _search,
                      hint: l.searchHint,
                      onQuery: (v) => setState(() => _query = v),
                    ),
                  ),
                  Expanded(
                    child: shown.isEmpty
                        ? EmptyState(
                            icon: list.isEmpty
                                ? Icons.audio_file_rounded
                                : Icons.search_off_rounded,
                            message: list.isEmpty
                                ? l.memoryFormatEmpty
                                : l.noResults,
                          )
                        : ListView.builder(
                            padding: EdgeInsets.zero.withDock(context),
                            itemCount: shown.length,
                            itemExtent: extent,
                            itemBuilder: (_, i) => LiveTrackRow(
                              track: shown[i],
                              compact: compact,
                              selection: selection,
                              onTap: () => ctrl.playFromList(shown, i),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
