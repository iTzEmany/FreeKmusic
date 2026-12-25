import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_info.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/tray_providers.dart';

/// Desktop: the window closes to the tray. Off where there is no tray.
class CloseToTrayTile extends ConsumerWidget {
  const CloseToTrayTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final available = ref.watch(trayAvailableProvider);
    return SwitchListTile(
      key: const ValueKey('close-to-tray'),
      title: Text(l.closeToTray),
      subtitle: Text(available ? l.closeToTrayHint : l.closeToTrayUnavailable),
      value: available && ref.watch(settingsProvider.select((s) => s.closeToTray)),
      onChanged: available
          ? (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(closeToTray: v))
          : null,
    );
  }
}

class VersionTile extends StatelessWidget {
  const VersionTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.info_outline),
    title: Text(context.l10n.appVersion(kAppVersion)),
  );
}

class LicensesTile extends StatelessWidget {
  const LicensesTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.description_outlined),
    title: Text(context.l10n.licenses),
    subtitle: Text(context.l10n.aboutLicenseGpl),
    onTap: () => showLicensePage(context: context),
  );
}

class CedictTile extends StatelessWidget {
  const CedictTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    key: const ValueKey('about-cedict'),
    leading: const Icon(Icons.translate_rounded),
    title: const Text('CC-CEDICT'),
    subtitle: SelectableText(context.l10n.aboutCedictBody),
  );
}
