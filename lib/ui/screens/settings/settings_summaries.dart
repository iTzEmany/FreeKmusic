import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/online/download_choice.dart';
import '../../../core/app_info.dart';
import '../../../core/constants.dart';
import '../../../core/platform.dart';
import '../../../core/text/format_utils.dart';
import '../../../providers/activity_log_providers.dart';
import '../../../providers/backup_providers.dart';
import '../../../providers/memory_providers.dart';
import '../../../services/radio/country_names.dart' show countryNameIn;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/share_providers.dart';
import '../../../providers/custom_themes_providers.dart';
import '../../../core/audio/audio_prefs.dart' show TransitionMode;
import '../../theme/app_theme.dart';
import '../../theme/theme_providers.dart' show wallpaperSelectedProvider;
import 'accent_picker.dart';
import 'download_settings_tiles.dart';
import 'settings_pages.dart';
import 'transition_settings_tiles.dart';

/// The line under an index entry. Reads providers that are already loaded.
String settingsSummary(BuildContext context, WidgetRef ref, SettingsPage p) {
  final l = context.l10n;
  final s = ref.watch(settingsProvider);
  switch (p) {
    case SettingsPage.appearance:
      final customId = customThemeIdOf(s.theme);
      final custom = customId == null
          ? null
          : ref.watch(customThemesProvider).byId(customId);
      final wallpaper = ref.watch(wallpaperSelectedProvider);
      final theme =
          (wallpaper ? l.themeWallpaper : custom?.name) ??
          switch (s.theme == kSystemTheme ? null : appThemeIdFromName(s.theme)) {
            null => l.themeSystem,
            AppThemeId.notte => l.themeNotte,
            AppThemeId.oled => l.themeOled,
            AppThemeId.chiaro => l.themeChiaro,
          };
      final size = s.fontScale < 1 ? l.textSmall : (s.fontScale > 1 ? l.textLarge : l.textNormal);
      return [
        theme,
        if (!wallpaper) accentLabel(l, accentFromName(s.accent)),
        l.summaryTextSize(size.toLowerCase()),
      ].join(', ');
    case SettingsPage.playback:
      final t = transitionLabel(l, s.transition);
      return [
        s.transition == TransitionMode.crossfade
            ? '$t ${l.summaryCrossfade(s.crossfadeSeconds)}'
            : t,
        if (s.normalizeVolume) l.summaryNormalizeOn,
      ].join(', ');
    case SettingsPage.library:
      final folders = ref.watch(foldersProvider).value?.length;
      final tracks = ref.watch(trackCountProvider).value;
      // Nothing until both are known: no "0 cartelle, 0 brani" flash.
      return folders == null || tracks == null
          ? ''
          : l.summaryLibrary(folders, tracks);
    case SettingsPage.daylist:
      return l.daylistSummaryPage(
        ref.watch(daylistConfigProvider).slots.where((s) => s.enabled).length,
      );
    case SettingsPage.online:
      if (!kEnableYoutube) return s.autoEnrich ? l.autoEnrich : l.settingsOnline;
      final country = s.chartCountry;
      return [
        l.summaryDownload(downloadChoiceLabel(l, DownloadChoice.of(s.downloadFormat, s.downloadQuality))),
        if (country.isNotEmpty) countryNameIn(country, s.language, country),
      ].join(', ');
    case SettingsPage.network:
      final n = ref.watch(trustedDevicesProvider).all.length;
      final devices = n == 0 ? null : l.summaryTrusted(n);
      if (!isAndroid) return devices ?? ref.watch(deviceNameProvider);
      return [s.mobileData ? l.summaryMobileOn : l.summaryWifiOnly, ?devices].join(', ');
    case SettingsPage.backup:
      final last = ref.watch(backupLastAtProvider);
      return last == null ? l.summaryBackup : l.summaryBackupLast(DateFormat.yMMMd(l.localeName).format(last));
    case SettingsPage.about:
      return l.appVersion(kAppVersion);
    case SettingsPage.shortcuts:
      return l.summaryShortcuts;
  }
}

/// Read only when someone else already measured: the index never starts the count.
String memorySummary(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final bytes = ref.read(memoryTotalsProvider.exists) ? ref.watch(memoryTotalsProvider).value?.sizeBytes : null;
  return bytes == null ? l.summaryMemoryIdle : l.summaryMemory(formatBytes(bytes, l.localeName));
}

/// How many lines of the Registro are to look at, when it is loaded: the index reads nothing for it.
String logSummary(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final n = ref.read(activityLogProvider.exists)
      ? ref.watch(activityLogProvider.select((s) => s.loaded && s.error == null ? s.attentionCount : null))
      : null;
  if (n == null) return l.summaryLogIdle;
  return n == 0 ? l.logSummaryOk : l.logSummaryAttention(n);
}
