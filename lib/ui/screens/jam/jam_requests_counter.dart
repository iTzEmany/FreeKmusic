import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_request_list.dart';
import '../../theme/tokens.dart';

/// How many requests wait; a tap asks the shell for the sheet. Nothing when none does.
class JamRequestsCounter extends ConsumerWidget {
  const JamRequestsCounter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(jamRequestListProvider.select((l) => l.waiting));
    if (n == 0) return const SizedBox.shrink();
    final cc = context.cc;
    final label = context.l10n.jamRequestsCounter(n);
    void open() => ref.read(jamRequestsOpenProvider.notifier).open();
    return Semantics(
      button: true,
      label: label,
      onTap: open,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: open,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: CcDims.gap48, minHeight: CcDims.gap48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap4),
                decoration: ShapeDecoration(color: cc.accent, shape: const StadiumBorder()),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: CcDims.gap4,
                  children: [
                    Icon(Icons.person_add_alt_1_rounded, size: 18, color: cc.onAccent),
                    Text('$n', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cc.onAccent)),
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
