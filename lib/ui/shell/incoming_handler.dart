import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../providers/exportify_providers.dart' show incomingAudioProvider, incomingPathProvider, incomingTextProvider;
import '../../providers/jam_providers.dart';
import '../../providers/jam_remote_providers.dart' show jamBridgeProvider;
import '../../providers/move_providers.dart' show moveProvider, MovePhase;
import '../../providers/open_files_providers.dart' show openFilesProvider, openPlaylistsProvider;
import '../../providers/share_hub.dart';
import '../../providers/speaker_providers.dart';
import '../../services/online/search/shared_text.dart';
import '../screens/import/import_flow.dart' show openImportFile;
import '../screens/jam/jam_request_dialog.dart';
import '../screens/online/shared_file_screen.dart' show openSharedFile;
import '../screens/jam/speaker_sheets.dart';
import '../screens/share/incoming_offer_dialog.dart';
import '../screens/share/pairing_dialogs.dart';
import 'shared_collection_import.dart';
import 'shazam_share.dart';

/// A playlist file (.m3u/.m3u8) opens its page; any other file goes to the import.
Future<void> routeIncomingFile(BuildContext context, WidgetRef ref, String path) {
  final ext = p.extension(path).toLowerCase();
  if (ext == '.m3u8' || ext == '.m3u') return openSharedFile(context, ref, path);
  return openImportFile(context, ref, path);
}

/// The name of the folder holding [path] (null at a root).
String? _folderName(String path) {
  final n = p.basename(p.dirname(path));
  return n.isEmpty || n == p.separator ? null : n;
}

/// Files, audio and text arriving from another app (Android intents, «Apri con»).
void listenIncoming(BuildContext context, WidgetRef ref) {
    // A ZIP/CSV opened with Codecore from another app (Android).
    ref.listen(incomingPathProvider, (_, next) {
      final path = next.value;
      if (path == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) routeIncomingFile(context, ref, path);
      });
    });
    // .m3u/.m3u8 opened on the computer («Apri con», a second launch): the page of the file.
    ref.listen(openPlaylistsProvider, (_, next) {
      final paths = next.value;
      if (paths == null) return;
      // Not awaited: openSharedFile only returns when its page is popped, which would hold back the next file.
      // Every file gets its page, stacked in order (the last one on top).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final path in paths) {
          if (!context.mounted) return;
          openSharedFile(context, ref, path, from: _folderName(path)).catchError((Object e, StackTrace st) {
            AppLog.w('playlist file page failed', e, st);
          });
        }
      });
    });
    // Audio opened with «Apri con» (Android): plays through OpenFiles, like on the computer.
    ref.listen(incomingAudioProvider, (_, next) {
      final paths = next.value;
      if (paths == null) return;
      ref.read(openFilesProvider).handle(paths).catchError((Object e, StackTrace st) {
        AppLog.w('open-with audio failed', e, st);
      });
    });
    // Text shared from another app: a link opens like a pasted one in Cerca.
    ref.listen(incomingTextProvider, (_, next) {
      final text = next.value?.text;
      if (text == null) return;
      final shared = routeSharedText(text);
      final query = switch (shared) {
        SharedLink(:final url) => url,
        PlainShare(text: final t) => t,
        ShazamShare() || SharedCollection() || InvalidShareLink() => '',
      };
      if (shared is SharedCollection || shared is InvalidShareLink) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) handleSharedPage(context, ref, shared);
        });
        return;
      }
      if (shared is ShazamShare) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) handleShazamShare(context, ref, shared);
        });
        return;
      }
      if (query.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) openSearchWith(context, ref, query);
      });
    });
}

/// Dialogs and keep-alives that live as long as the shell.
void listenShellPrompts(BuildContext context, WidgetRef ref) {
    ref.listen(shareOffersProvider, (_, next) {
      final o = next.value;
      if (o == null) return;
      showDialog<void>(
        context: context,
        builder: (_) => IncomingOfferDialog(offer: o),
      );
    });
    ref.listen(pairRequestsProvider, (_, next) {
      final r = next.value;
      if (r == null) return;
      if (ref.read(moveProvider).phase == MovePhase.pairing) return; // the move screen shows this PIN
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PairRequestDialog(request: r),
      );
    });
    ref.listen(jamRequestsProvider, (_, next) {
      final r = next.value;
      if (r == null) return;
      showDialog<void>(
        context: context,
        builder: (_) => JamRequestDialog(request: r),
      );
    });
    // Permission and «È una cassa?» (Android; the stream is silent elsewhere).
    ref.listen(speakerPromptsProvider, (_, next) {
      final p = next.value;
      if (p != null) showSpeakerPrompt(context, p);
    });
    // The remote bridge's switch and the speaker's Jam live as long as the shell.
    ref.listen(jamBridgeProvider, (_, _) {}); // keep-alive only, no rebuild
    final speakerJam = ref.watch(speakerJamProvider);
    ref.listen(speakerOfferProvider, (_, next) {
      if (next.value == true) {
        showSpeakerOffer(context, speakerJam);
      } else {
        closeSpeakerOffer();
      }
    });
}
