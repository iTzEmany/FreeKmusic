import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import '../../core/platform.dart';

import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';

/// Whether [showCcSheet] opens a content-high dialog here (wide desktop) instead of a bottom sheet.
bool ccSheetIsDialog(BuildContext context) =>
    isDesktop && MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;

/// Route name of the dialog that stands for a sheet on a wide desktop.
const kCcSheetRoute = 'ccSheet';

/// Every bottom sheet opens through here: 250 ms, none with «Riduci animazioni».
Future<T?> showCcSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool? showDragHandle,
  BoxConstraints? constraints,
  String? barrierLabel,
  ShapeBorder? shape,
}) {
  final d = ccDuration(context, CcMotion.sheet);
  // Wide desktop windows get a centred dialog as tall as its content (F-103): same
  // signature and result, no handle. Phones and narrow windows keep the bottom sheet.
  if (ccSheetIsDialog(context)) {
    return showDialog<T>(
      context: context,
      useRootNavigator: true,
      routeSettings: const RouteSettings(name: kCcSheetRoute),
      barrierLabel: barrierLabel ?? MaterialLocalizations.of(context).closeButtonLabel,
      builder: (dc) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: CcDims.sheetMaxWidth,
            maxHeight: MediaQuery.sizeOf(dc).height * 0.8,
          ),
          // Focus starts on the first control; Esc and the focus return come from the route.
          // The handle's room stays when the caller asked for one: content does not touch the edge.
          child: _FirstFocus(
            child: Padding(
              padding: EdgeInsets.only(top: showDragHandle == true ? CcDims.gap24 : 0),
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    showDragHandle: showDragHandle,
    shape: shape,
    // Always the root route: its barrier covers the dock (phone) and the sidebar, side
    // panel and player bar (wide), so a sheet is never drawn under them.
    useRootNavigator: true,
    // Full width up to the theme's cap (F-30): a short sheet is not a narrow card.
    constraints: constraints ??
        BoxConstraints(
          minWidth: min(CcDims.sheetMaxWidth, MediaQuery.sizeOf(context).width),
          maxWidth: CcDims.sheetMaxWidth,
        ),
    // Flutter's Italian scrimLabel is «Rete»: never leave the default.
    barrierLabel: barrierLabel ?? MaterialLocalizations.of(context).closeButtonLabel,
    sheetAnimationStyle: AnimationStyle(duration: d, reverseDuration: d),
  );
}

/// One row of an action sheet. Closing returns [value]; [onTap] runs after the sheet is gone.
class CcAction<T> {
  const CcAction({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.selected = false,
    this.destructive = false,
    this.semanticsLabel,
    this.disabledNote,
    this.note,
  });

  final IconData icon;
  final String label;
  final T? value;
  final FutureOr<void> Function()? onTap;

  /// Marks the current choice (sort orders): shows a check at the end.
  final bool selected;

  /// Drawn in `cc.error` and moved to the end of the sheet.
  final bool destructive;

  /// What a screen reader says instead of [label] (e.g. to add the state of a switch).
  final String? semanticsLabel;

  /// Why the row is off: it is greyed, says this and does not react.
  final String? disabledNote;

  /// A second line that says what else the action does.
  final String? note;
}

/// Action sheet: optional [header] (or [title]/[subtitle]), [groups] of 59 dp rows
/// separated by dividers, destructive rows always last. Returns the chosen value.
Future<T?> showCcActionSheet<T>({
  required BuildContext context,
  required List<List<CcAction<T>>> groups,
  Widget? header,
  String? title,
  String? subtitle,
  Listenable? refresh,
  List<List<CcAction<T>>> Function()? regroup,
}) {
  // With [refresh] the open sheet takes the groups again from [regroup] on each notification.
  List<List<CcAction<T>>> layout(List<List<CcAction<T>>> gs) {
    final normal = [
      for (final g in gs)
        [
          for (final a in g)
            if (!a.destructive) a,
        ],
    ].where((g) => g.isNotEmpty).toList();
    final destructive = [
      for (final g in gs)
        for (final a in g)
          if (a.destructive) a,
    ];
    return [...normal, if (destructive.isNotEmpty) destructive];
  }

  final head =
      header ??
      (title == null
          ? null
          : ListTile(
              title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: subtitle == null ? null : Text(subtitle),
            ));
  return showCcSheet<T>(
    context: context,
    isScrollControlled: true,
    barrierLabel: context.l10n.close,
    builder: (sheet) {
      final cc = sheet.cc;
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.85,
        ),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: title != null,
          label: title,
          child: SafeArea(
            child: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: refresh ?? const AlwaysStoppedAnimation(0),
                builder: (_, _) {
                  final all = layout(regroup == null ? groups : regroup());
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (head != null) Semantics(header: true, child: head),
                      for (var i = 0; i < all.length; i++) ...[
                        if (i > 0 || head != null) const Divider(height: 1),
                        for (final (j, a) in all[i].indexed)
                          // At least 59 dp: a long label or a big text scale grows the row.
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 59),
                            child: ListTile(
                              key: ValueKey<Object>(a.value ?? a.label),
                              autofocus: i == 0 && j == 0,
                              leading: Icon(
                                a.icon,
                                color: a.destructive ? cc.danger : null,
                              ),
                              title: Text(
                                a.label,
                                semanticsLabel: a.semanticsLabel,
                                style: a.destructive
                                    ? TextStyle(color: cc.danger)
                                    : null,
                              ),
                              trailing: a.selected
                                  ? Icon(Icons.check_rounded, color: cc.accent)
                                  : null,
                              selected: a.selected,
                              enabled: a.disabledNote == null,
                              subtitle: (a.disabledNote ?? a.note) == null ? null : Text((a.disabledNote ?? a.note)!),
                              onTap: () async {
                                Navigator.of(sheet).pop(a.value);
                                try {
                                  await a.onTap?.call();
                                } on Object catch (e, st) {
                                  AppLog.w(
                                    'sheet action failed: ${a.label}',
                                    e,
                                    st,
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Moves focus to the first focusable control once the dialog is on screen.
class _FirstFocus extends StatefulWidget {
  const _FirstFocus({required this.child});
  final Widget child;

  @override
  State<_FirstFocus> createState() => _FirstFocusState();
}

class _FirstFocusState extends State<_FirstFocus> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = FocusScope.of(context);
      final f = scope.focusedChild;
      if (f == null || f == scope) scope.nextFocus();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
