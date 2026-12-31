import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/platform.dart' show isDesktop;
import 'l10n/app_localizations.dart';
import 'providers/database_providers.dart' show folderRepositoryProvider;
import 'providers/equalizer_providers.dart';
import 'providers/resume_on_connect_providers.dart' show resumeOnConnectProvider;
import 'providers/karaoke_providers.dart';
import 'providers/folder_actions.dart' show ensureDefaultFolder, scanWithPermission;
import 'providers/jam_providers.dart' show jamOnlineFailuresProvider;
import 'providers/open_files_providers.dart';
import 'providers/player_streams.dart' show audioHandlerProvider;
import 'providers/volume_zero_pause_provider.dart';
import 'providers/podcast_providers.dart' show podcastOrphansStartProvider;
import 'providers/offline_providers.dart' show offlineStartProvider;
import 'providers/radio_providers.dart' show radioAiredStoreProvider;
import 'providers/settings_providers.dart';
import 'providers/share_hub.dart';
import 'providers/genre_pick_providers.dart';
import 'providers/genre_reread_providers.dart';
import 'providers/traits_start_provider.dart';
import 'providers/artist_country_providers.dart';
import 'providers/background_completion_providers.dart' show backgroundCompletionProvider;
import 'providers/startup_providers.dart'
    show enrichCompleterStartProvider, mp3LengthFixStartProvider, permissionRescanProvider, autoBackupStartProvider;
import 'providers/better_version_providers.dart' show trashSweepStartProvider;
import 'providers/stream_providers.dart' show streamEnrichTriggerProvider;
import 'ui/widgets/top_route.dart';
import 'ui/theme/theme_providers.dart';
import 'providers/update_providers.dart';
import 'providers/youtube_providers.dart' show promoteErrorsProvider;
import 'providers/activity_log_providers.dart';
import 'providers/import_notification_providers.dart';
import 'providers/podcast_background_providers.dart';
import 'core/app_log.dart';
import 'l10n/l10n_ext.dart';
import 'ui/screens/onboarding/onboarding_gate.dart';
import 'providers/dislike_store_provider.dart' show dislikeStoreProvider;
import 'providers/permission_providers.dart';
import 'providers/releases_providers.dart' show releaseCheckControllerProvider;
import 'providers/spectrum_providers.dart' show spectrumWarmupProvider;
import 'ui/screens/settings/update_tiles.dart' show updateSnackBar;
import 'ui/screens/settings/whats_new_page.dart' show showWhatsNew;
import 'ui/shell/app_shell.dart';
import 'ui/shell/drop_overlay.dart';
import 'ui/widgets/app_icon_sync.dart';
import 'ui/widgets/track_actions.dart' show TrackMenuHost;
import 'ui/widgets/user_activity_scope.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/status_bar.dart';
import 'ui/theme/tokens.dart' show CcTiming;
import 'data/settings/json_file_store.dart' show desktopSettingsFile;
import 'providers/player_streams.dart' show isPlayingProvider;
import 'ui/widgets/show_msg.dart' show CcSnackContent;

const _updateSnack = Duration(seconds: 8);

final _messengerKey = GlobalKey<ScaffoldMessengerState>();
final _navigatorKey = GlobalKey<NavigatorState>();

bool _settingsNoticeShown = false;

/// Shows, after the first frame, what happened to settings.json at start when it was not the plain case (once per run).
void showSettingsNoticeOnce() {
  if (_settingsNoticeShown || desktopSettingsFile?.notice == null) return;
  _settingsNoticeShown = true;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Builder(builder: (c) => CcSnackContent(_settingsNotice(c) ?? '', CcTiming.msg))),
    );
  });
}

String? _settingsNotice(BuildContext c) => switch (desktopSettingsFile?.notice) {
  'settings_restored_from_backup' => c.l10n.settingsNoticeBackup,
  'settings_restored_from_plugin' => c.l10n.settingsNoticePlugin,
  'settings_reset' => c.l10n.settingsNoticeReset,
  _ => null,
};

class CodecoreApp extends ConsumerWidget {
  const CodecoreApp({super.key});

  void _watchServices(WidgetRef ref) {
    ref.watch(shareAutoStartProvider);
    // Alive from the start, so the Registro has the real times of what ends.
    ref.listen(activityLogProvider, (_, _) {});
    ref.watch(equalizerApplierProvider);
    ref.watch(karaokeBaseApplierProvider);
    ref.watch(karaokeAutoProvider);
    // Enriches a streamed track as soon as it has its row (D-351).
    ref.listen(streamEnrichTriggerProvider, (_, _) {});
    ref.watch(outputRouteSyncProvider);
    // «Barre di frequenza»: the track that plays is analyzed, player open or not (D-1095).
    ref.watch(spectrumWarmupProvider);
    // A chosen Bluetooth device connects: the queue plays on (Android, R-340).
    ref.watch(resumeOnConnectProvider);
    ref.listen(volumeZeroPauseProvider, (_, _) {});
    ref.listen(settingsFlushOnPauseProvider, (_, _) {});
    ref.watch(importNotificationProvider);
    // Checks for new releases of followed artists (starts once settled).
    ref.watch(releaseCheckControllerProvider);
    ref.watch(podcastBackgroundProvider);
    // Opens dislikes.json and imports the old «disliked» records before any SuggestionLog.clear.
    ref.read(dislikeStoreProvider);
    // Completes the library in the background (starts once settled).
    ref.watch(enrichCompleterStartProvider);
    ref.watch(backgroundCompletionProvider); // its foreground service and charge job (Android)
    // Corrects once the lengths of mp3 files read wrong before (starts once settled).
    ref.watch(mp3LengthFixStartProvider);
    ref.watch(permissionRescanProvider);
    ref.listen(audioPermissionProvider, (_, _) {});
    ref.watch(autoBackupStartProvider);
    ref.watch(trashSweepStartProvider);
    ref.watch(podcastOrphansStartProvider);
    // Fills the Offline area while the app is open or playing (only with «Offline automatico» on).
    ref.watch(offlineStartProvider);
    // Reads the genres of the existing library again, in the background (starts once settled).
    ref.watch(genreRereadStartProvider);
    // Computes big genre and style of the songs (phase 273, starts once settled).
    ref.watch(genrePickStartProvider);
    // Languages of the lyrics and measuring of the songs (phase 281, starts once settled).
    ref.watch(traitsStartProvider);
    // Looks up where the library's artists come from, only with the enrichment on (starts once settled).
    ref.watch(artistCountryStartProvider);
    // Empties the folder of downloaded updates (starts once settled).
    ref.watch(updatesCleanupProvider);
  }

  void _listenNotices(WidgetRef ref) {
    // A new version, at most once a day and only if the user asked for it.
    ref.listen(updateOnStartProvider, (_, next) {
      final info = next.value;
      // Not on top of «Aggiornata alla X»: that start has the page only.
      if (info == null || ref.read(whatsNewOnStartProvider).value != null) return;
      final c = _navigatorKey.currentState?.overlay?.context;
      if (c == null) {
        AppLog.w('no navigator to show the update notice on');
        return;
      }
      _messengerKey.currentState?.showSnackBar(updateSnackBar(c, info, _updateSnack));
    });
    // «Aggiornata alla X», once after an update.
    ref.listen(whatsNewOnStartProvider, (_, next) {
      final info = next.value;
      final c = _navigatorKey.currentState?.overlay?.context;
      if (info != null && c != null && c.mounted) showWhatsNew(c, info);
    });
    ref.listen(promoteErrorsProvider, (_, next) {
      final e = next.value;
      if (e != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Builder(
              builder: (c) => CcSnackContent(
                e.noSpace ? c.l10n.promoteNoSpace : c.l10n.promoteFailed,
                CcTiming.msg,
              ),
            ),
          ),
        );
      }
    });
    ref.listen(openOutsideProvider, (_, next) {
      final paths = next.value;
      final c = _navigatorKey.currentState?.overlay?.context;
      if (paths == null || c == null) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Builder(builder: (c) => CcSnackContent(c.l10n.openOutsideLibrary(paths.length), CcTiming.msg)),
          action: SnackBarAction(
            label: c.l10n.openAddToLibrary,
            onPressed: () => unawaited(ref.read(openFilesProvider).addToLibrary(paths)),
          ),
        ),
      );
    });
    ref.listen(openPortalProvider, (_, next) {
      if (next.value == null) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Builder(builder: (c) => CcSnackContent(c.l10n.openPortalFile, CcTiming.msg))),
      );
    });
    ref.listen(jamOnlineFailuresProvider, (_, next) {
      final r = next.value;
      if (r != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Builder(
              builder: (c) =>
                  CcSnackContent(c.l10n.jamOnlineFailed(r.title), CcTiming.msg),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _watchServices(ref);
    _listenNotices(ref);
    final s = ref.watch(settingsProvider);
    final themeColors = ref.watch(themeColorsProvider);
    final themeBackground = ref.watch(themeBackgroundProvider);
    ref.read(audioHandlerProvider)
      ..recordHistory = s.recordHistory
      ..onAired = ref.read(radioAiredStoreProvider).record
      ..setNormalize(s.normalizeVolume)
      ..setSpeed(s.playbackSpeed)
      ..setTransition(
        s.transition,
        plainInAlbum: s.crossfadePlainInAlbum,
        crossfadeSeconds: s.crossfadeSeconds,
      );
    return MaterialApp(
      title: 'FreeKmusic',
      scaffoldMessengerKey: _messengerKey,
      navigatorKey: _navigatorKey,
      navigatorObservers: [ref.read(topRouteProvider)],
      scrollBehavior: const AppScrollBehavior(),
      debugShowCheckedModeBanner: false,
      theme: buildThemeFromColors(
        themeColors,
        s.compactMode,
        pageBackdrop: themeBackground.isCustom,
      ),
      locale: Locale(s.language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        // App setting OR system flag; system text scale times the app one, capped at 2.0 (D-31).
        data: MediaQuery.of(context).copyWith(
          disableAnimations:
              s.reducedMotion || MediaQuery.disableAnimationsOf(context),
          textScaler: AppTextScaler(
            MediaQuery.textScalerOf(context),
            s.fontScale,
          ).clamp(maxScaleFactor: 2.0),
        ),
        child: ThemedStatusBar(
          colors: themeColors,
          child: Consumer(
            builder: (_, ref, page) => AppBackground(
              colors: themeColors,
              background: themeBackground,
              // Only an animated one asks the player: the others have nothing to hold.
              drift: themeBackground.animated && (ref.watch(isPlayingProvider).value ?? false),
              child: page!,
            ),
            child: UserActivityScope(child: _withDrop(ref, child ?? const SizedBox.shrink())),
          ),
        ),
      ),
      home: TrackMenuHost(
        child: AppIconSync(
          child: OnboardingGate(
            offerMove: true,
            ensureFolder: () => ensureDefaultFolder(
              ref.read(folderRepositoryProvider),
              () => scanWithPermission(ref),
            ),
            child: const AppShell(),
          ),
        ),
      ),
    );
  }
}

Widget _withDrop(WidgetRef ref, Widget child) =>
    isDesktop ? DropOverlay(onAudio: ref.read(openFilesProvider).handle, child: child) : child;

/// System scaler (kept, so non-linear Android scaling survives) times the app setting.
/// Value equality matters: an unequal scaler on every rebuild makes MediaQuery
/// relayout every Text in the app.
@visibleForTesting
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.base, this.app);

  final TextScaler base;
  final double app;

  @override
  double scale(double fontSize) => base.scale(fontSize) * app;

  @override
  double get textScaleFactor => scale(1);

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler && other.base == base && other.app == app;

  @override
  int get hashCode => Object.hash(base, app);
}

/// Lets the mouse drag scrollables (horizontal shelves/chips on desktop).
/// Shift+wheel already scrolls horizontally in Flutter; a plain wheel is left
/// alone so it keeps scrolling the vertical page under a shelf.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.mouse,
      };
}
