import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/cc_app_bar.dart';
import 'daylist_labels.dart';

/// The one way to the list of suitable songs of the slot at [slot].
void openSuitableSongs(BuildContext context, int slot) => ShellNav.open<void>(context, SuitableSongsScreen(slot));

/// Placeholder: task 282.6 fills it with the songs.
class SuitableSongsScreen extends StatelessWidget {
  const SuitableSongsScreen(this.slot, {super.key});

  final int slot;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: CcAppBar(compactTitle: true, title: daylistSlotName(context.l10n, slot)));
}
