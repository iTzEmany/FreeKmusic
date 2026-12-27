import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';

export 'panel_theme.dart';

/// Below this height the panel goes compact: a short window has no room for the full chrome.
const kCompactPanelHeight = 420.0;

/// One tab of the [PanelShell] bottom bar.
class PanelTab {
  const PanelTab({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Frame of the player panels (sheet or docked side column): grab handle, page, bottom tabs.
/// The sheet's own drag closes it; the handle only shows where to pull.
class PanelShell extends StatelessWidget {
  const PanelShell({
    super.key,
    required this.child,
    this.tabs = const [],
    this.selected = 0,
    this.onTab,
    this.onClose,
    this.docked = false,
    this.shrink = false,
  });

  final Widget child;
  final List<PanelTab> tabs;
  final int selected;
  final ValueChanged<int>? onTab;

  /// When given, the titled [PanelPage] shows «Chiudi».
  final VoidCallback? onClose;
  final bool docked;

  /// As tall as the content, up to the constraints (the page's body must shrink-wrap).
  final bool shrink;

  /// Whether the shell around [context] is short: pages drop what is not essential.
  static bool compactOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PanelScope>()?.compact ?? false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => _frame(context, compact: c.maxHeight < kCompactPanelHeight),
  );

  Widget _frame(BuildContext context, {required bool compact}) {
    return Column(
      mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
      children: [
        // Compact: the header alone drags the sheet.
        if (!docked && !compact)
          ExcludeSemantics(
            // A transparent box is hit-testable, so the whole strip drags the sheet.
            child: ColoredBox(
              color: Colors.transparent,
              child: SizedBox(
                height: CcDims.gap32,
                width: double.infinity,
                child: Center(
                  child: Container(
                    width: 40,
                    height: CcDims.gap4,
                    decoration: BoxDecoration(
                      color: context.cc.textMuted,
                      borderRadius: BorderRadius.circular(CcDims.rBar),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Flexible(
          fit: shrink ? FlexFit.loose : FlexFit.tight,
          // Keyed: the page keeps its state when the handle comes or goes.
          key: const ValueKey('panel-page'),
          child: _PanelScope(docked: docked, onClose: onClose, compact: compact, shrink: shrink, child: child),
        ),
        if (tabs.isNotEmpty) _tabBar(context, compact),
      ],
    );
  }

  Widget _tabBar(BuildContext context, bool compact) => DecoratedBox(
    decoration: BoxDecoration(border: Border(top: BorderSide(color: context.cc.separator))),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: CcDims.gap10, vertical: CcDims.gap4)
            : const EdgeInsets.fromLTRB(CcDims.gap10, CcDims.gap8, CcDims.gap10, CcDims.gap12),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: context.l10n.panelsLabel,
          child: IntrinsicHeight( // a label on two lines makes the other tabs as tall
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CcDims.gap4,
              children: [
                for (final (i, tab) in tabs.indexed)
                  Expanded(
                    child: _Tab(tab, selected: i == selected, compact: compact, onTap: () => onTab?.call(i)),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({
    required this.docked,
    required this.onClose,
    required this.compact,
    required this.shrink,
    required super.child,
  });

  final bool docked, compact, shrink;
  final VoidCallback? onClose;

  @override
  bool updateShouldNotify(_PanelScope old) => docked != old.docked || onClose != old.onClose || compact != old.compact;
}

class _Tab extends StatelessWidget {
  const _Tab(this.tab, {required this.selected, required this.compact, required this.onTap});

  final PanelTab tab;
  final bool selected, compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final radius = BorderRadius.circular(CcDims.rSheet);
    final icon = Icon(tab.icon, size: 20, color: selected ? cc.accent : cc.textMuted);
    final label = Text(
      tab.label,
      maxLines: compact ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      // As in the mockup (and Material's own bar): a quarter of a phone cannot hold a word at 200%.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: selected ? cc.text : cc.textMuted),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? cc.accent.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? CcDims.gap48 : 56),
              child: Padding(
                padding: const EdgeInsets.all(CcDims.gap2),
                child: compact
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: CcDims.gap4,
                        children: [icon, Flexible(child: label)],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: CcDims.gap2,
                        children: [icon, label],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One panel: header, action bar and a body that scrolls by itself (and pads itself).
/// With a null [title] (desktop side panel) there is no heading and no «Chiudi».
class PanelPage extends StatefulWidget {
  const PanelPage({
    super.key,
    this.title,
    this.subtitle,
    this.actions = const [],
    required this.body,
  });

  /// The body slot, for layout tests.
  static const bodyKey = ValueKey('panel-body');

  final String? title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget body;

  @override
  State<PanelPage> createState() => _PanelPageState();
}

class _PanelPageState extends State<PanelPage> {
  // The actions move between the header and their own line on a rotation: their State goes with them.
  final _actionsKey = GlobalKey();

  String? get title => widget.title;
  String? get subtitle => widget.subtitle;
  List<Widget> get actions => widget.actions;

  Widget _actions() => Wrap(
    key: _actionsKey,
    spacing: CcDims.gap4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: actions,
  );

  @override
  Widget build(BuildContext context) {
    // Compact: title, actions and «Chiudi» in one row, no subtitle.
    final oneRow = title != null && PanelShell.compactOf(context);
    final shrink = context.dependOnInheritedWidgetOfExactType<_PanelScope>()?.shrink ?? false;
    return Column(
      mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (oneRow)
          _compactHeader(context, title!)
        else if (title != null)
          _header(context, title!)
        else if (subtitle != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
            child: Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ),
        if (!oneRow && actions.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: CcDims.gap48),
            child: Padding(
              // 4 + the button's own 12: the first icon sits on the 16 dp edge.
              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap4),
              child: _actions(),
            ),
          ),
        Flexible(key: PanelPage.bodyKey, fit: shrink ? FlexFit.loose : FlexFit.tight, child: widget.body),
      ],
    );
  }

  Widget _titleText(BuildContext context, String title, {required int maxLines}) => Semantics(
    header: true,
    child: Text(
      title,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        fontVariations: const [FontVariation.weight(800)],
      ),
    ),
  );

  Widget? _closeButton(BuildContext context) {
    final onClose = context.dependOnInheritedWidgetOfExactType<_PanelScope>()?.onClose;
    if (onClose == null) return null;
    return IconButton(
      onPressed: onClose,
      tooltip: context.l10n.close,
      visualDensity: VisualDensity.standard,
      icon: const Icon(Icons.close_rounded),
    );
  }

  Widget _compactHeader(BuildContext context, String title) => ColoredBox(
    color: Colors.transparent,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CcDims.gap48),
      child: Padding(
        padding: const EdgeInsets.only(left: CcDims.margin, right: CcDims.gap6),
        child: LayoutBuilder(
          builder: (context, c) => Row(
            spacing: CcDims.gap8,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * 0.4),
                child: _titleText(context, title, maxLines: 1),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  // Unbounded width here: the Wrap stays on one line.
                  child: _actions(),
                ),
              ),
              ?_closeButton(context),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _header(BuildContext context, String title) {
    final theme = Theme.of(context).textTheme;
    // Transparent but hit-testable: dragging the header drags the sheet.
    return ColoredBox(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.only(left: CcDims.margin, right: CcDims.gap6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _titleText(context, title, maxLines: 2),
                    // The line is kept when empty: every title sits at the same height.
                    Text(subtitle ?? '', style: theme.bodySmall),
                  ],
                ),
              ),
              ?_closeButton(context),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text button of a panel's action bar, at least 48x48 even with a compact density.
class PanelAction extends StatelessWidget {
  const PanelAction({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  /// Spoken (and shown as tooltip) instead of [label].
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final muted = context.cc.textMuted;
    final button = TextButton.icon(
      onPressed: busy ? null : onPressed,
      style: _target.copyWith(
        // Disabled keeps the theme's own colour.
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? null : muted),
        iconColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? null : muted),
      ),
      icon: busy ? const _Spinner(18) : Icon(icon, size: 20),
      label: Text(label),
    );
    if (semanticsLabel == null) return button;
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: semanticsLabel,
      onTap: onPressed,
      child: Tooltip(message: semanticsLabel, child: button),
    );
  }
}

const _target = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48)),
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.padded,
);

/// A spinner that becomes a still icon with animations disabled.
class _Spinner extends StatelessWidget {
  const _Spinner(this.size);

  final double size;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? Icon(Icons.hourglass_empty_rounded, size: size)
      : SizedBox.square(
          dimension: size,
          child: const CircularProgressIndicator(strokeWidth: 3),
        );
}

/// Level-1 heading row of a panel body; [trailing] drops to its own line when it does not fit.
class PanelSection extends StatelessWidget {
  const PanelSection({super.key, required this.title, this.tag, this.trailing});

  final String title;
  final String? tag;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        header: true,
        headingLevel: 1,
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CcDims.gap8,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: CcDims.gap8,
                children: [
                  Text(title, style: theme.titleSmall?.copyWith(color: context.cc.textMuted)),
                  if (tag != null)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.cc.surface2,
                        borderRadius: BorderRadius.circular(CcDims.rCard),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                        child: Text(tag!, style: theme.labelSmall),
                      ),
                    ),
                ],
              ),
              if (trailing != null) Text(trailing!, style: theme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Level-2 heading inside a [PanelSection].
class PanelSubhead extends StatelessWidget {
  const PanelSubhead(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    headingLevel: 2,
    child: Text(title, style: Theme.of(context).textTheme.labelMedium),
  );
}

/// Loading, empty or failed panel body, centred and aligned to the top; scrolls when it does not fit
/// and also works inside another scroll view. Pads itself (16 dp at the sides).
class PanelState extends StatelessWidget {
  const PanelState.loading({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : icon = null,
       actionIcon = null,
       secondaryIcon = null,
       actionOutlined = false,
       secondaryLabel = null,
       onSecondary = null,
       _error = false;

  const PanelState.empty({
    super.key,
    required IconData this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.actionIcon,
    this.secondaryIcon,
    this.actionOutlined = false,
  }) : _error = false;

  const PanelState.error({
    super.key,
    required this.title,
    this.message,
    required String retryLabel,
    required VoidCallback onRetry,
  }) : icon = Icons.cloud_off_rounded,
       actionLabel = retryLabel,
       onAction = onRetry,
       actionIcon = Icons.refresh_rounded,
       secondaryIcon = null,
       actionOutlined = false,
       secondaryLabel = null,
       onSecondary = null,
       _error = true;

  /// Null = loading (spinner).
  final IconData? icon;
  final String title;
  final String? message, actionLabel, secondaryLabel;
  final VoidCallback? onAction, onSecondary;
  final IconData? actionIcon, secondaryIcon;

  /// The first button outlined too (a repeat such as «Cerca ancora»).
  final bool actionOutlined;
  final bool _error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final loading = icon == null;
    // «Annulla» while loading is the quiet button, not the main one.
    final action = actionLabel == null ? null : Text(actionLabel!);
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap24),
          child: Column(
            spacing: CcDims.gap12,
            children: [
              if (loading)
                const _Spinner(28)
              else
                Icon(icon, size: 32, color: _error ? context.cc.danger : context.cc.textMuted),
              Semantics(
                container: true,
                liveRegion: loading || _error,
                child: Column(
                  spacing: CcDims.gap4,
                  children: [
                    Text(title, style: theme.titleMedium, textAlign: TextAlign.center),
                    if (message != null) Text(message!, style: theme.bodyMedium, textAlign: TextAlign.center),
                  ],
                ),
              ),
              if (action != null || secondaryLabel != null)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: CcDims.gap10,
                  runSpacing: CcDims.gap8,
                  children: [
                    if (action != null)
                      loading || actionOutlined
                          ? OutlinedButton.icon(
                              onPressed: onAction,
                              style: _target,
                              icon: _buttonIcon(actionIcon),
                              label: action,
                            )
                          : FilledButton.icon(
                              onPressed: onAction,
                              style: _target,
                              icon: _buttonIcon(actionIcon),
                              label: action,
                            ),
                    if (secondaryLabel != null)
                      OutlinedButton.icon(
                        onPressed: onSecondary,
                        style: _target,
                        icon: _buttonIcon(secondaryIcon),
                        label: Text(secondaryLabel!),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget? _buttonIcon(IconData? icon) => icon == null ? null : Icon(icon, size: 20);
}
