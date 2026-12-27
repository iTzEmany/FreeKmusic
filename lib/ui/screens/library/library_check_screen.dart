import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/duplicate_providers.dart';
import '../../../providers/library_check_providers.dart';
import '../../../providers/second_opinion_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../enrich_preview_dialog.dart';
import 'library_check/check_header.dart';
import 'library_check/check_hooks.dart';
import 'library_check/check_meta.dart';
import 'library_check/check_section_body.dart';
import 'library_check/check_tile.dart';
import 'second_opinion_log_screen.dart';
import '../../widgets/page_frame.dart';

/// «Controllo libreria» (F-1006, D-861): every problem of the library as one section with one rule, its count
/// and its action. A phone opens the sections in place; a wide window lists them on the left and shows the
/// chosen one on the right. [initialSection] opens (and scrolls to) a section: the entries of Memory and Settings.
class LibraryCheckScreen extends ConsumerStatefulWidget {
  const LibraryCheckScreen({super.key, this.initialSection});

  final LibraryCheckSection? initialSection;

  /// Opens the screen from a page; counts are computed again on arrival.
  static Future<void> open(
    BuildContext context,
    WidgetRef ref, {
    LibraryCheckSection? section,
  }) {
    ref.read(libraryCheckActionsProvider).refresh();
    return ShellNav.open<void>(
      context,
      LibraryCheckScreen(initialSection: section),
    );
  }

  @override
  ConsumerState<LibraryCheckScreen> createState() => _LibraryCheckScreenState();
}

class _LibraryCheckScreenState extends ConsumerState<LibraryCheckScreen> {
  late final Set<LibraryCheckSection> _open = {?widget.initialSection};
  LibraryCheckSection? _picked; // wide layout
  final _keys = {for (final s in LibraryCheckSection.values) s: GlobalKey()};
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      // runs on its own, like the old screens
      if (mounted) {
        ref.read(libraryCheckActionsProvider).onOpen();
      }
    });
  }

  /// A section with no problem is still listed (with its empty state); only «nothing found online» hides at 0.
  List<LibraryCheckSection> _visible(Map<LibraryCheckSection, int> counts) => [
    for (final s in kCheckOrder)
      if (s != LibraryCheckSection.nothingFound ||
          (counts[s] ?? 0) > 0 ||
          widget.initialSection == s)
        s,
  ];

  void _toggle(LibraryCheckSection s) =>
      setState(() => _open.contains(s) ? _open.remove(s) : _open.add(s));

  void _scrollToInitial() {
    final s = widget.initialSection;
    if (_scrolled || s == null) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _keys[s]!.currentContext;
      if (c != null && c.mounted) {
        Scrollable.ensureVisible(c, duration: Duration.zero);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final job = ref.watch(secondOpinionJobProvider);
    final dups = ref.watch(
      duplicateSearchProvider.select(
        (d) => d.phase == DuplicatePhase.done ? d.groups.length : null,
      ),
    );
    return CheckHooks(
      preview: showEnrichPreview,
      child: Scaffold(
        appBar: CcAppBar(
          title: l.lcheckTitle,
          actions: [
            if (job.log.isNotEmpty && !job.running)
              TextButton(
                key: const ValueKey('check-log'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => ShellNav.open<void>(
                  context,
                  const SecondOpinionLogScreen(),
                ),
                child: Text(l.secondOpinionLogTitle),
              ),
          ],
        ),
        body: AsyncBody<Map<LibraryCheckSection, int>>(
          value: ref.watch(libraryCheckCountsProvider),
          onRetry: () => ref.invalidate(libraryCheckCountsProvider),
          data: (sql) {
            final counts = {...sql, LibraryCheckSection.duplicates: ?dups};
            final sections = _visible(counts);
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? PageFrame.maxWidth : CcDims.listWidth),
                child: wide
                    ? _wide(context, sections, counts)
                    : _narrow(context, sections, counts),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _narrow(
    BuildContext context,
    List<LibraryCheckSection> sections,
    Map<LibraryCheckSection, int> counts,
  ) {
    _scrollToInitial();
    final divider = Divider(height: 1, color: context.cc.surface2);
    return ListView(
      padding: EdgeInsets.zero.withDock(context),
      children: [
        const CheckHeader(),
        divider,
        CheckSectionsLabel(count: sections.length),
        for (final s in sections) ...[
          divider,
          CheckSectionTile(
            key: _keys[s],
            section: s,
            count: counts[s],
            open: _open.contains(s),
            onTap: () => _toggle(s),
          ),
          if (_open.contains(s))
            ColoredBox(
              color: context.cc.surface1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: CcDims.gap12),
                child: CheckSectionBody(
                  key: ValueKey('check-body-${s.name}'),
                  section: s,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _wide(
    BuildContext context,
    List<LibraryCheckSection> sections,
    Map<LibraryCheckSection, int> counts,
  ) {
    final l = context.l10n;
    final cc = context.cc;
    final picked = sections.contains(_picked)
        ? _picked!
        : sections.contains(widget.initialSection)
        ? widget.initialSection!
        : sections.firstWhere(
            (s) => (counts[s] ?? 0) > 0,
            orElse: () => sections.first,
          );
    final n = counts[picked];
    return Column(
      children: [
        const CheckHeader(),
        Divider(height: 1, color: cc.surface2),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 320,
                child: ListView(
                  padding: EdgeInsets.zero.withDock(context),
                  children: [
                    CheckSectionsLabel(count: sections.length),
                    for (final s in sections)
                      CheckSectionTile(
                        section: s,
                        count: counts[s],
                        open: s == picked,
                        chevron: false,
                        onTap: () => setState(() => _picked = s),
                      ),
                  ],
                ),
              ),
              VerticalDivider(width: 1, color: cc.surface2),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero.withDock(context),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        CcDims.margin,
                        CcDims.gap16,
                        CcDims.margin,
                        0,
                      ),
                      child: Text(
                        n == null
                            ? picked.title(l)
                            : '${picked.title(l)} ${checkNum(context, n)}',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    CheckSectionBody(
                      key: ValueKey('check-body-${picked.name}'),
                      section: picked,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
