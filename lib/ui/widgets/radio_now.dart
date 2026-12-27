import 'track_kind.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../providers/radio_providers.dart';
import '../../core/radio/radio_station.dart';
import '../screens/radio/radio_actions.dart';
import '../theme/app_theme.dart' show ccIconDensity;
import '../theme/tokens.dart';
import 'motion.dart';
import '../../core/audio/queue_id.dart';

/// The station behind [track], or null when it is not a radio entry.
/// Watches the registry, so a screen rebuilds if the entry changes.
RadioStation? radioOfTrack(WidgetRef ref, Track track) =>
    track.trackKind == TrackKind.online ? ref.watch(onlineEntriesProvider)?.radioOf(QueueId(track.id))?.station : null;

/// Same, for code that only reads (menus).
RadioStation? radioOfTrackRead(WidgetRef ref, Track track) =>
    track.trackKind == TrackKind.online ? ref.read(onlineEntriesProvider)?.radioOf(QueueId(track.id))?.station : null;

/// Whether the radio is connecting, or down and waiting to try again.
typedef RadioLink = ({bool connecting, DateTime? retryAt});

RadioLink radioLinkOf(WidgetRef ref) => ref.watch(radioLinkProvider).value ?? (connecting: false, retryAt: null);

bool radioIsLive(RadioLink link) => !link.connecting && link.retryAt == null;

/// «In diretta», «Mi collego…» or «Connessione persa»: every player says the same.
String radioState(AppLocalizations l, RadioLink link) =>
    link.retryAt != null ? l.radioLost : (link.connecting ? l.radioConnecting : l.radioLive);

/// What the screens write for a station: the title on air (or the name) and
/// the line below it (the name when something is on air, else the [radioState]).
({String title, String subtitle}) radioTexts(AppLocalizations l, RadioStation s, String? onAir, RadioLink link) =>
    onAir == null || !radioIsLive(link) ? (title: s.name, subtitle: radioState(l, link)) : (title: onAir, subtitle: s.name);

/// Heart that saves or takes out the station, for the players.
class RadioHeartButton extends ConsumerWidget {
  const RadioHeartButton({super.key, required this.station, this.color});

  final RadioStation station;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final saved = ref.watch(savedRadioIdsProvider.select((s) => s.contains(station.id)));
    return IconButton(
      visualDensity: ccIconDensity,
      tooltip: saved ? l.radioUnsave : l.radioSave,
      onPressed: () => toggleSavedRadio(context, ref, station),
      icon: HeartIcon(favorite: saved, color: saved ? cc.accent : (color ?? cc.text)),
    );
  }
}
