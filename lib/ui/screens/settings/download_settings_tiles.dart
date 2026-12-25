import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/youtube_providers.dart';
import '../../../providers/yt_dlp_update_providers.dart';
import '../../../core/online/download_choice.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/choice_dialog.dart';
import '../../widgets/yt_dlp_update_button.dart';
import '../../widgets/show_msg.dart';

String downloadChoiceLabel(AppLocalizations l, DownloadChoice c) => switch (c) {
  DownloadChoice.original => l.downloadChoiceOriginal,
  DownloadChoice.m4a => l.downloadChoiceM4a,
  DownloadChoice.mp3High => l.downloadChoiceMp3High,
  DownloadChoice.mp3Light => l.downloadChoiceMp3Light,
  DownloadChoice.saveSpace => l.downloadChoiceSaveSpace,
};

String _choiceHint(AppLocalizations l, DownloadChoice c) => switch (c) {
  DownloadChoice.original => l.downloadChoiceOriginalHint,
  DownloadChoice.m4a => l.downloadChoiceM4aHint,
  DownloadChoice.mp3High => l.downloadChoiceMp3HighHint,
  DownloadChoice.mp3Light => l.downloadChoiceMp3LightHint,
  DownloadChoice.saveSpace => l.downloadChoiceSaveSpaceHint,
};

/// The bottom sheet with the five choices; null when dismissed. Tapping the ticked one returns it
/// too: it turns a stored «≈» pair into the exact one.
Future<DownloadChoice?> _pickChoice(BuildContext context, DownloadChoice current) => showCcSheet<DownloadChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) => SafeArea(
    child: SingleChildScrollView(
      child: RadioGroup<DownloadChoice>(
        groupValue: current,
        onChanged: (c) => Navigator.pop(sheet, c ?? current),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(header: true, child: ListTile(title: Text(sheet.l10n.qualityDownload))),
            for (final c in DownloadChoice.values)
              RadioListTile<DownloadChoice>(
                value: c,
                toggleable: true,
                title: Text(downloadChoiceLabel(sheet.l10n, c)),
                subtitle: Text(_choiceHint(sheet.l10n, c)),
              ),
          ],
        ),
      ),
    ),
  ),
);

/// F-1627: quality and format of the downloads, one choice.
class DownloadChoiceTile extends ConsumerWidget {
  const DownloadChoiceTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final choice = ref.watch(settingsProvider.select((s) => DownloadChoice.of(s.downloadFormat, s.downloadQuality)));
    return ListTile(
      leading: const Icon(Icons.high_quality_outlined),
      title: Text(l.qualityDownload),
      subtitle: Text(downloadChoiceLabel(l, choice)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final settings = ref.read(settingsProvider.notifier);
        final picked = await _pickChoice(context, choice);
        if (picked == null) return;
        settings.update((s) => s.copyWith(downloadFormat: picked.format, downloadQuality: picked.quality));
      },
    );
  }
}

class DownloadParallelTile extends ConsumerWidget {
  const DownloadParallelTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final n = ref.watch(settingsProvider.select((s) => s.downloadParallel));
    return ListTile(
      leading: const Icon(Icons.stacked_line_chart),
      title: Text(l.downloadParallel),
      subtitle: Text(l.downloadParallelHint),
      trailing: Text('$n'),
      onTap: () async {
        final v = await showChoiceDialog<int>(
          context,
          title: l.downloadParallel,
          options: [for (final v in const [1, 2, 3]) (value: v, label: '$v')],
          current: n,
        );
        if (v != null) {
          ref.read(settingsProvider.notifier).update((c) => c.copyWith(downloadParallel: v));
        }
      },
    );
  }
}

class DownloadRateTile extends ConsumerWidget {
  const DownloadRateTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rate = ref.watch(
      settingsProvider.select((s) => s.downloadRateLimitKBps),
    );
    return ListTile(
      leading: const Icon(Icons.speed),
      title: Text(l.downloadRateLimit),
      trailing: Text(_rateLabel(l, _rateChoices.contains(rate) ? rate : 0)),
      onTap: () async {
        final v = await showChoiceDialog<int>(
          context,
          title: l.downloadRateLimit,
          options: [for (final v in _rateChoices) (value: v, label: _rateLabel(l, v))],
          current: _rateChoices.contains(rate) ? rate : 0,
        );
        if (v != null) {
          ref
              .read(settingsProvider.notifier)
              .update((c) => c.copyWith(downloadRateLimitKBps: v));
        }
      },
    );
  }
}

const _rateChoices = [0, 500, 1000, 2000];

String _rateLabel(AppLocalizations l, int kb) => kb == 0
    ? l.downloadRateNone
    : kb >= 1000
    ? l.downloadRateMb(kb ~/ 1000)
    : l.downloadRateKb(kb);

class SearchCacheTile extends ConsumerWidget {
  const SearchCacheTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final n = ref.watch(searchCacheCountProvider).value ?? 0;
    return ListTile(
      leading: const Icon(Icons.manage_search),
      title: Text(l.searchCacheClear),
      subtitle: Text(l.searchCacheCount(n)),
      enabled: n > 0,
      onTap: () async {
        await ref.read(searchCacheProvider).clear();
        ref.invalidate(searchCacheCountProvider);
        if (!context.mounted) return;
        showMsg(context, l.searchCacheCleared);
      },
    );
  }
}

class YtDlpTile extends ConsumerWidget {
  const YtDlpTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = ref.watch(ytDlpStatusProvider);
    final update = ref.watch(ytDlpUpdateProvider);
    final version = status.value?.version;
    final message =
        ytDlpUpdateMessage(l, update) ??
        (status.value?.outdated ?? false ? l.ytDlpTooOld : null);
    return ListTile(
      leading: const Icon(Icons.download_for_offline_outlined),
      title: Text(
        status.isLoading
            ? 'yt-dlp …'
            : version == null
            ? l.ytDlpUnknownVersion
            : l.ytDlpVersion(version),
      ),
      subtitle: message == null ? null : Text(message),
      // Android updates the embedded yt-dlp by itself on first use.
      trailing: isDesktop ? const YtDlpUpdateButton() : null,
    );
  }
}
