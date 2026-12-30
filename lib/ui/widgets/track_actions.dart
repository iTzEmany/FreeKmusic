import 'dart:async';

import '../../services/files/reveal_in_folder.dart';
import 'cc_sheet.dart';
import 'dislike_sheet.dart';
import 'cover_picker_sheet.dart';
import '../../providers/cover_ops.dart';
import 'track_artists_sheet.dart';
import '../../services/online/catalog/artist_link_resolver.dart';


import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart';
import '../../core/platform.dart';
import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/equalizer_providers.dart';
import '../../core/share/share_fragment.dart' show SharedKind;
import '../../providers/library_add_providers.dart';
import '../../providers/pending_playlist_adds.dart' show addToPlaylistTag;
import '../../providers/settings_providers.dart' show settingsProvider;
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show audioHandlerProvider, currentTrackProvider, onlineEntriesProvider;
import '../../providers/preview_providers.dart';
import '../../providers/suggestion_actions.dart';
import '../../providers/track_ops.dart';
import '../../providers/free_space_providers.dart';
import '../../providers/track_state_providers.dart';
import '../../providers/youtube_providers.dart' show downloadIndexProvider;
import 'download_bar.dart';
import 'track_details_sheet.dart';
import '../screens/playlists/playlist_dialogs.dart';
import '../screens/playlists/playlist_picker.dart';
import '../screens/enrich_preview_dialog.dart';
import '../screens/settings/equalizer_screen.dart';
import '../screens/devices/devices_sheet.dart';
import '../screens/track_edit_dialog.dart';
import '../screens/library/album_detail_screen.dart';
import '../screens/library/better_version_sheet.dart';
import '../../providers/better_version_providers.dart' show betterVersionAvailableProvider;
import '../screens/online/artist_picker_sheet.dart';
import '../screens/online/online_album_screen.dart';
import '../shell/shell_nav.dart';
import '../../core/online/yt_types.dart' show YtResult;
import '../../data/repositories/stream_key.dart'
    show displayArtist, keyOfStreamPath, streamPathOf, streamResultOfRow;
import '../../data/repositories/track_kinds.dart';
import '../../providers/library_providers.dart';
import '../theme/tokens.dart';
import 'track_art.dart';
import 'radio_now.dart';
import '../screens/radio/radio_actions.dart';
import '../screens/radio/radio_station_sheet.dart';
import '../screens/radio/radio_labels.dart' show radioQualityLine;
import '../../providers/radio_providers.dart' show savedRadioIdsProvider;
import '../../core/radio/radio_station.dart';
import '../../providers/external_share_provider.dart';
import 'confirm.dart';
import 'library_mark_actions.dart';
import '../../providers/library_mark_providers.dart';
import 'delete_tracks.dart';
import 'favorite_actions.dart';
import '../../core/text/format_utils.dart';
import '../../services/jam/jam_models.dart' show jamFullResult;
import 'share_collection.dart';
import 'trim_sheet.dart';
import 'genre_edit_sheet.dart';
import 'track_actions/traits_sheet.dart';
import 'show_msg.dart';
import 'action_catalog.dart';
import 'context_menu.dart';

part 'track_actions/online_actions.dart';
part 'track_actions/library_actions.dart';
part 'track_actions/menu.dart';
part 'track_actions/details.dart';
part 'track_actions/online_result_actions.dart';

/// One entry of the track menu.
class TrackAction {
  const TrackAction(
    this.icon,
    this.label,
    this.run, {
    this.destructive = false,
    this.onStreamRow = false,
    this.onOnlineEntry = false,
    this.note,
  });

  final bool destructive;

  /// Kept in the menu of a streamed shadow row (kind 2).
  final bool onStreamRow;

  /// Kept in the menu of a saved online entry that is bound to its library row (it plays under a negative id).
  final bool onOnlineEntry;
  final IconData icon;
  final String label;
  final Future<void> Function() run;

  /// A second line on the sheet (the pointer menu has none).
  final String? note;
}

class TrackActionGroup {
  const TrackActionGroup(this.title, this.actions);

  final String title;
  final List<TrackAction> actions;
}

/// The queue entry [id] was downloaded or promoted meanwhile (it still plays under its online id).
bool Function(String) _inLibrary(WidgetRef ref) =>
    isLibraryArtistIn(ref.read(artistsProvider).value ?? const []);

bool entryInLibrary(WidgetRef ref, int id) {
  final r = ref.read(onlineEntriesProvider)?[QueueId(id)]?.result;
  return r != null && ref.read(trackStateProvider(r.indexKey)) != TrackState.online;
}

