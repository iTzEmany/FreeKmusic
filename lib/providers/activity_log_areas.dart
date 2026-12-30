import 'package:material_ui/material_ui.dart' show IconData, Icons;

import 'activity_kind.dart';

/// The filters of the Registro; [all] is not an area of any line.
enum LogArea { all, songs, online, system }

/// Whether this version knows the stored `kind` of a line.
bool isKnownLogKind(String kind) =>
    kind == 'correction' || ActivityKind.values.asNameMap().containsKey(kind);

/// The area of a stored `kind`; an unknown one (a newer app) is [LogArea.system].
LogArea areaOfKind(String kind) => switch (ActivityKind.values.asNameMap()[kind]) {
  null => kind == 'correction' ? LogArea.songs : LogArea.system,
  ActivityKind.download ||
  ActivityKind.transfer ||
  ActivityKind.import ||
  ActivityKind.scan ||
  ActivityKind.enrich ||
  ActivityKind.enrichBackground ||
  ActivityKind.secondOpinion ||
  ActivityKind.cleanup ||
  ActivityKind.genreReread ||
  ActivityKind.artistCountries ||
  ActivityKind.playbackFailed ||
  ActivityKind.vanished ||
  ActivityKind.measure => LogArea.songs,
  ActivityKind.podcastRefresh || ActivityKind.radio || ActivityKind.releases || ActivityKind.offline => LogArea.online,
  ActivityKind.backup || ActivityKind.ytDlp => LogArea.system,
};

/// The icon of a line, by its stored `kind`.
IconData logKindIcon(String kind) => switch (ActivityKind.values.asNameMap()[kind]) {
  null => kind == 'correction' ? Icons.edit_note_rounded : Icons.error_outline_rounded,
  ActivityKind.download => Icons.download_rounded,
  ActivityKind.transfer => Icons.send_rounded,
  ActivityKind.import => Icons.table_view_rounded,
  ActivityKind.scan => Icons.folder_outlined,
  ActivityKind.enrich || ActivityKind.enrichBackground => Icons.auto_fix_high_rounded,
  ActivityKind.secondOpinion => Icons.fact_check_outlined,
  ActivityKind.cleanup => Icons.album_outlined,
  ActivityKind.genreReread => Icons.sell_outlined,
  ActivityKind.artistCountries => Icons.map_outlined,
  ActivityKind.playbackFailed => Icons.play_arrow_rounded,
  ActivityKind.vanished => Icons.music_off_rounded,
  ActivityKind.podcastRefresh => Icons.mic_rounded,
  ActivityKind.radio => Icons.radio_rounded,
  ActivityKind.releases => Icons.new_releases_outlined,
  ActivityKind.offline => Icons.cloud_outlined,
  ActivityKind.measure => Icons.speed_rounded,
  ActivityKind.backup => Icons.file_upload_outlined,
  ActivityKind.ytDlp => Icons.link_rounded,
};
