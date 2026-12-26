import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/smart_search.dart' show SearchIndex;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/ui_providers.dart' show librarySearchFocusProvider, librarySearchRequestProvider, searchPrefillProvider;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/activity_button.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/new_playlist_menu.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/tab_header.dart';
import '../playlists/export_dialog.dart';
import '../smart/smart_playlist_editor.dart';
import 'library_body.dart';
import 'library_recent_searches.dart';
import 'library_results.dart';

/// The Library tab: a page of buttons with their counts, and the lens on everything saved.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  bool _searching = false;
  final _searchController = TextEditingController();
  late final FocusNode _searchFocus = ref.read(librarySearchFocusProvider);

  @override
  void dispose() {
    _warm?.close();
    _searchController.dispose();
    super.dispose();
  }

  String _text = '';
  ProviderSubscription<AsyncValue<SearchIndex>>? _warm;

  void _setSearching(bool v) {
    _text = '';
    if (!v) _searchController.clear();
    // Index built on opening, before the first key (as Cerca does).
    _warm?.close();
    if (!v) _searchFocus.unfocus(); // the keyboard goes down at once
    _warm = v ? ref.listenManual(searchIndexProvider, (_, _) {}) : null;
    setState(() => _searching = v);
    // Focused at once, so the keyboard is up; the field exists after this frame.
    if (v) WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
  }

  /// Recent searches while the field is empty, the results otherwise.
  Widget _resultsPane(String text) => text.isEmpty
                          ? LibraryRecentSearches(
                              onPick: (q) {
                                _searchController.text = q;
                                _searchController.selection =
                                    TextSelection.collapsed(offset: q.length);
                                setState(() => _text = q.trim());
                                rememberLibrarySearch(ref, q);
                              },
                            )
                          : LibraryResults(
                              onOpened: () => rememberLibrarySearch(ref, text),
                              text: text,
                              onOnline: () {
                                ref
                                    .read(searchPrefillProvider.notifier)
                                    .set(text);
                                _setSearching(false);
                                ShellNav.showSearch(context, ref);
                              },
                            );

  /// Back and Esc first leave a selection made in the results.
  void _back() {
    if (ref.read(selectionProvider(SelectionKey.search.key)).active) {
      ref.read(selectionProvider(SelectionKey.search.key).notifier).clear();
    } else {
      _setSearching(false);
    }
  }

  Widget _header() {
    final l = context.l10n;
    return TabHeader(
      l.navLibrary,
      key: const ValueKey('library-header'),
      actions: [
        const ActivityButton(),
        IconButton(
          tooltip: l.librarySearchEverything,
          icon: const Icon(Icons.search_rounded),
          onPressed: () => _setSearching(true),
        ),
        IconButton(
          tooltip: l.exportAllPlaylists,
          icon: const Icon(Icons.upload_file_rounded),
          onPressed: () => exportAllPlaylistsFlow(context, ref),
        ),
        NewPlaylistMenu(onSmart: () => ShellNav.open<bool>(context, const SmartPlaylistEditor())),
      ],
    );
  }

  Widget _searchRow() => Padding(
    key: const ValueKey('library-search-row'),
    padding: const EdgeInsets.fromLTRB(CcDims.gap4, CcDims.gap12, CcDims.margin, CcDims.gap8),
    child: Row(
      children: [
        BackButton(onPressed: _back),
        Expanded(
          child: CcSearchField(
            key: const ValueKey('library-search-bar'),
            controller: _searchController,
            focusNode: _searchFocus,
            hint: context.l10n.librarySearchHint,
            onQuery: (v) {
              if (_searching) setState(() => _text = v);
            },
            onSubmitted: (v) => rememberLibrarySearch(ref, v),
            onCloseEmpty: () => _setSearching(false),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(librarySearchRequestProvider, (_, _) {
      _searching ? _searchFocus.requestFocus() : _setSearching(true);
    });
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: CallbackShortcuts(
        bindings: {
          if (_searching) const SingleActivator(LogicalKeyboardKey.escape): _back,
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: PageFrame(
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: ccDuration(context, CcMotion.enter),
                    child: _searching ? _searchRow() : _header(),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        // Kept mounted so the scroll position survives the search.
                        Positioned.fill(
                          child: ExcludeFocus(
                            excluding: _searching,
                            child: Offstage(offstage: _searching, child: const LibraryBody()),
                          ),
                        ),
                        if (_searching)
                          Positioned.fill(key: const ValueKey('library-results'), child: _resultsPane(_text)),
                      ],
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
