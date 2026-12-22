import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';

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
  });

  final Widget child;
  final List<PanelTab> tabs;
  final int selected;
  final ValueChanged<int>? onTab;

  /// When given, the titled [PanelPage] shows «Chiudi».
  final VoidCallback? onClose;
  final bool docked;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!docked)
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
        Expanded(
          child: _PanelScope(docked: docked, onClose: onClose, child: child),
        ),
        if (tabs.isNotEmpty) _tabBar(context),
      ],
    );
  }

  Widget _tabBar(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(border: Border(top: BorderSide(color: context.cc.separator))),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.gap10, CcDims.gap8, CcDims.gap10, CcDims.gap12),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: context.l10n.panelsLabel,
          child: Row(
            spacing: CcDims.gap4,
            children: [
              for (final (i, tab) in tabs.indexed)
                Expanded(child: _Tab(tab, selected: i == selected, onTap: () => onTab?.call(i))),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required this.docked, required this.onClose, required super.child});

  final bool docked;
  final VoidCallback? onClose;

  @override
  bool updateShouldNotify(_PanelScope old) => docked != old.docked || onClose != old.onClose;
}

class _Tab extends StatelessWidget {
  const _Tab(this.tab, {required this.selected, required this.onTap});

  final PanelTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final radius = BorderRadius.circular(CcDims.rSheet);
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
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.all(CcDims.gap2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: CcDims.gap2,
                  children: [
                    Icon(tab.icon, size: 20, color: selected ? cc.accent : cc.textMuted),
                    Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: selected ? cc.text : cc.textMuted,
                      ),
                    ),
                  ],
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
class PanelPage extends StatelessWidget {
  const PanelPage({
    super.key,
    this.title,
    this.subtitle,
    this.actions = const [],
    required this.body,
  });

  final String? title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          _header(context, title!)
        else if (subtitle != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap20, vertical: CcDims.gap8),
            child: Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ),
        if (actions.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: CcDims.gap48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap10),
              child: Wrap(
                spacing: CcDims.gap4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions,
              ),
            ),
          ),
        Expanded(child: body),
      ],
    );
  }

  Widget _header(BuildContext context, String title) {
    final theme = Theme.of(context).textTheme;
    final onClose = context.dependOnInheritedWidgetOfExactType<_PanelScope>()?.onClose;
    // Transparent but hit-testable: dragging the header drags the sheet.
    return ColoredBox(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.only(left: CcDims.gap20, right: CcDims.gap6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontVariations: const [FontVariation.weight(800)],
                        ),
                      ),
                    ),
                    if (subtitle != null) Text(subtitle!, style: theme.bodySmall),
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  tooltip: context.l10n.close,
                  visualDensity: VisualDensity.standard,
                  icon: const Icon(Icons.close_rounded),
                ),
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
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: busy ? null : onPressed,
    style: _target,
    icon: busy ? const _Spinner(18) : Icon(icon, size: 20),
    label: Text(label),
  );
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

/// Loading, empty or failed panel body, aligned to the top; scrolls when it does not fit
/// and also works inside another scroll view. Pads itself (16 dp at the sides).
class PanelState extends StatelessWidget {
  const PanelState.loading({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : icon = null,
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
       secondaryLabel = null,
       onSecondary = null,
       _error = true;

  /// Null = loading (spinner).
  final IconData? icon;
  final String title;
  final String? message, actionLabel, secondaryLabel;
  final VoidCallback? onAction, onSecondary;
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: CcDims.gap4,
                  children: [
                    Text(title, style: theme.titleMedium),
                    if (message != null) Text(message!, style: theme.bodyMedium),
                  ],
                ),
              ),
              if (action != null || secondaryLabel != null)
                Wrap(
                  spacing: CcDims.gap10,
                  runSpacing: CcDims.gap8,
                  children: [
                    if (action != null)
                      loading
                          ? OutlinedButton(onPressed: onAction, style: _target, child: action)
                          : FilledButton(onPressed: onAction, style: _target, child: action),
                    if (secondaryLabel != null)
                      OutlinedButton(onPressed: onSecondary, style: _target, child: Text(secondaryLabel!)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
