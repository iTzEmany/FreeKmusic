import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/update_providers.dart';
import '../../../services/online/net/update_checker.dart';
import '../../widgets/show_msg.dart' show CcSnackContent;
import 'update_page.dart';
import 'whats_new_page.dart';

// The three rows are empty while no release repository is configured.

class UpdateCheckTile extends ConsumerWidget {
  const UpdateCheckTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(releaseRepoProvider).isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.system_update_alt_rounded),
      title: Text(context.l10n.updateCheck),
      subtitle: Text(context.l10n.updateCheckHint),
      onTap: () => showUpdate(context),
    );
  }
}

class WhatsNewTile extends ConsumerWidget {
  const WhatsNewTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(releaseRepoProvider).isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.new_releases_outlined),
      title: Text(context.l10n.whatsNewTile),
      onTap: () async {
        final info = await ref.read(whatsNewProvider).notes();
        if (context.mounted) await showWhatsNew(context, info);
      },
    );
  }
}

class UpdateOnStartTile extends ConsumerWidget {
  const UpdateOnStartTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(releaseRepoProvider).isEmpty) return const SizedBox.shrink();
    return SwitchListTile(
      title: Text(context.l10n.updateOnStart),
      subtitle: Text(context.l10n.updateOnStartHint),
      value: ref.watch(checkUpdatesOnStartProvider),
      onChanged: ref.read(checkUpdatesOnStartProvider.notifier).set,
    );
  }
}

/// The start-up notice: «Aggiorna» opens the update page on the release found.
SnackBar updateSnackBar(BuildContext context, UpdateInfo info, Duration duration) {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void open() {
    messenger.hideCurrentSnackBar();
    showUpdate(context, info: info);
  }

  return SnackBar(
    duration: duration,
    persist: false, // D-541: every snackbar times out
    content: Semantics(
      button: true,
      child: InkWell(onTap: open, child: CcSnackContent(l.updateAvailable(info.version), duration)),
    ),
    action: SnackBarAction(label: l.updateDo, onPressed: open),
  );
}
