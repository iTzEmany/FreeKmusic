import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/user_activity_provider.dart';
import '../theme/tokens.dart';
import 'search_input_decoration.dart';

/// Search field with a ✕: with text it clears, empty and focused it hides the
/// keyboard, empty and unfocused (without [onCloseEmpty]) there is no ✕.
class CcSearchField extends ConsumerStatefulWidget {
  const CcSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hint,
    this.onSubmitted,
    this.onChanged,
    this.onQuery,
    this.debounce = CcTiming.debounce,
    this.onClear,
    this.onCloseEmpty,
    this.bare = false,
    this.autofocus = false,
    this.clearOnEscape = false,
  });

  final TextEditingController controller;

  /// Optional: without it the field owns (and disposes) its own node.
  final FocusNode? focusNode;
  final String hint;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  /// Debounced, trimmed and de-duplicated text; at once on Enter and on ✕.
  final ValueChanged<String>? onQuery;

  /// Wait before [onQuery] while typing.
  final Duration debounce;
  final bool autofocus;

  /// Esc does what the ✕ does with text, and leaves an empty field.
  final bool clearOnEscape;

  /// What the ✕ does with text in the field (default: clear the controller).
  final VoidCallback? onClear;

  /// Empty field: the ✕ runs this (closes the search) instead of hiding the keyboard.
  final VoidCallback? onCloseEmpty;

  /// No fill and no border (the dock draws its own surface).
  final bool bare;

  @override
  ConsumerState<CcSearchField> createState() => _CcSearchFieldState();
}

class _CcSearchFieldState extends ConsumerState<CcSearchField> {
  FocusNode? _own;
  Timer? _debounce;
  String _last = '';
  String _query = '';

  // Off screen (another tab, section or page): the query waits, so nothing reaches the network (D-1108).
  bool _visible = true;
  VoidCallback? _held;

  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    if (!_visible || _held == null) return;
    // After the frame: onQuery changes the owner's state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _visible) _release();
    });
  }

  void _release() {
    final run = _held;
    _held = null;
    run?.call();
  }

  @override
  void didUpdateWidget(CcSearchField old) {
    super.didUpdateWidget(old);
    // A node passed later replaces the internal one.
    if (widget.focusNode != null && _own != null) {
      _own!.dispose();
      _own = null;
    }
    // The owner emptied the field itself («Cancella ricerca»): the same text typed again is a new query.
    // A query still waiting for its debounce goes with the text.
    if (widget.controller.text.isEmpty) {
      _debounce?.cancel();
      _held = null;
      _last = _query = '';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _own?.dispose();
    super.dispose();
  }

  // clear() does not fire onChanged: do it so the results follow.
  void _clear() {
    widget.controller.clear();
    _changed('', now: true, force: true);
  }

  void _changed(String text, {bool now = false, bool force = false}) {
    widget.onChanged?.call(text);
    if (text != _last) {
      _last = text;
      ref.read(userActivityProvider).touch();
    }
    _schedule(text, now: now, force: force);
  }

  // [force]: the owner may have changed the text behind our back (a picked history entry), so always report.
  void _schedule(String text, {bool now = false, bool force = false}) {
    final onQuery = widget.onQuery;
    if (onQuery == null) return;
    _debounce?.cancel();
    _held = null;
    final v = text.trim();
    if (v == _query && !force) return;
    void run() {
      _query = v;
      onQuery(v);
    }

    if (now || v.isEmpty) {
      run();
    } else {
      _debounce = Timer(widget.debounce, () => _visible ? run() : _held = run);
    }
  }

  void _submitted(String text) {
    widget.onSubmitted?.call(text);
    if (widget.onQuery != null) _schedule(text, now: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final controller = widget.controller;
    final focusNode = _node;
    final bare = widget.bare;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (_, _) {
        final hasText = controller.text.isNotEmpty;
        final focused = focusNode.hasFocus;
        final VoidCallback? action = hasText
            ? (widget.onClear ?? _clear)
            : widget.onCloseEmpty ?? (focused ? focusNode.unfocus : null);
        final decoration = searchInputDecoration(
          context,
          hint: widget.hint,
          // Nothing to clear and nothing to close: no ✕ at all.
          suffix: action == null
              ? null
              : IconButton(
                  tooltip: !hasText && widget.onCloseEmpty != null
                      ? l.closeSearch
                      : !hasText && focused
                      ? l.closeKeyboard
                      : l.clearSearch,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: action,
                ),
        );
        // The hint names the field for TalkBack; with text typed the hint is gone, so the label takes over.
        final field = Semantics(
          label: hasText ? widget.hint : null,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.search,
            autofocus: widget.autofocus,
            onSubmitted: _submitted,
            onChanged: _changed,
            decoration: bare
                ? decoration.copyWith(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                  )
                : decoration,
          ),
        );
        if (!widget.clearOnEscape) return field;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): hasText
                ? (widget.onClear ?? _clear)
                : focusNode.unfocus,
          },
          child: field,
        );
      },
    );
  }
}

/// The search of a list page, always visible under its title: «Search in
/// [name]» (or [hint]), 16 px sides, ✕ and Esc to clear.
class PageSearchBar extends StatelessWidget {
  const PageSearchBar({
    super.key,
    required this.controller,
    this.name,
    this.hint,
    this.onQuery,
    this.onSubmitted,
    this.onClear,
    this.focusNode,
    this.debounce = CcTiming.debounce,
  }) : assert(name != null || hint != null);

  final TextEditingController controller;

  /// What is searched, as the page titles it.
  final String? name;

  /// Replaces «Search in [name]».
  final String? hint;
  final ValueChanged<String>? onQuery;
  final ValueChanged<String>? onSubmitted;

  /// See [CcSearchField.onClear].
  final VoidCallback? onClear;
  final FocusNode? focusNode;

  /// See [CcSearchField.debounce].
  final Duration debounce;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CcDims.gap48),
      child: CcSearchField(
        controller: controller,
        focusNode: focusNode,
        onQuery: onQuery,
        onSubmitted: onSubmitted,
        onClear: onClear,
        debounce: debounce,
        hint: hint ?? context.l10n.searchInName(name!),
        clearOnEscape: true,
      ),
    ),
  );
}

/// Under this height (times the text scale) a page's search field scrolls with the page instead of staying fixed.
bool shortViewport(BuildContext context, double height) =>
    height < CcDims.shortViewport * MediaQuery.textScalerOf(context).scale(1);

/// The search of a sliver page: pinned under the title, or scrolling away on a short viewport.
/// It paints no background: the page wraps the slivers after it in `clipUnderPinned`.
class PageSearchSliver extends StatefulWidget {
  const PageSearchSliver({super.key, required this.child});

  /// A [PageSearchBar].
  final Widget child;

  @override
  State<PageSearchSliver> createState() => _PageSearchSliverState();
}

class _PageSearchSliverState extends State<PageSearchSliver> {
  // The field keeps its focus and text when the keyboard changes which sliver holds it.
  final _key = GlobalKey();

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final child = KeyedSubtree(key: _key, child: widget.child);
      return shortViewport(context, constraints.viewportMainAxisExtent)
          ? SliverToBoxAdapter(child: child)
          : PinnedHeaderSliver(child: child);
    },
  );
}
