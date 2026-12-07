import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../providers/library_check_providers.dart';

/// Order of the sections on the screen (the mockup's); «nothing found online» only shows with rows.
const kCheckOrder = [
  LibraryCheckSection.nothingFound,
  LibraryCheckSection.missingTags,
  LibraryCheckSection.noCover,
  LibraryCheckSection.noLyrics,
  LibraryCheckSection.missing,
  LibraryCheckSection.duplicates,
  LibraryCheckSection.lowQuality,
  LibraryCheckSection.broken,
  LibraryCheckSection.unavailable,
];

/// «1.391» in the language of the app.
String checkNum(BuildContext context, int n) => NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(n);

extension CheckSectionInfo on LibraryCheckSection {
  /// Only «Non trovati» and «Non più disponibili» are dangerous (rows to take off the library).
  bool get removable => this == LibraryCheckSection.missing || this == LibraryCheckSection.unavailable;

  /// Sections the enrichment job can fill in one go.
  bool get enrichable =>
      this == LibraryCheckSection.noCover || this == LibraryCheckSection.noLyrics || this == LibraryCheckSection.missingTags;

  IconData get icon => switch (this) {
    LibraryCheckSection.nothingFound => Icons.search_off_rounded,
    LibraryCheckSection.missingTags => Icons.label_outline_rounded,
    LibraryCheckSection.noCover => Icons.image_outlined,
    LibraryCheckSection.noLyrics => Icons.notes_rounded,
    LibraryCheckSection.missing => Icons.warning_amber_rounded,
    LibraryCheckSection.duplicates => Icons.copy_rounded,
    LibraryCheckSection.lowQuality => Icons.signal_cellular_alt_rounded,
    LibraryCheckSection.broken => Icons.broken_image_outlined,
    LibraryCheckSection.unavailable => Icons.cloud_off_rounded,
  };

  String title(AppLocalizations l) => switch (this) {
    LibraryCheckSection.nothingFound => l.lcheckNothingFoundTitle,
    LibraryCheckSection.missingTags => l.lcheckMissingTagsTitle,
    LibraryCheckSection.noCover => l.lcheckNoCoverTitle,
    LibraryCheckSection.noLyrics => l.lcheckNoLyricsTitle,
    LibraryCheckSection.missing => l.lcheckMissingTitle,
    LibraryCheckSection.duplicates => l.lcheckDuplicatesTitle,
    LibraryCheckSection.lowQuality => l.lcheckLowQualityTitle,
    LibraryCheckSection.broken => l.lcheckBrokenTitle,
    LibraryCheckSection.unavailable => l.lcheckUnavailableTitle,
  };

  String sub(AppLocalizations l, int count) => switch (this) {
    LibraryCheckSection.nothingFound => l.lcheckNothingFoundSub,
    LibraryCheckSection.missingTags => l.lcheckMissingTagsSub,
    LibraryCheckSection.noCover => l.lcheckNoCoverSub,
    LibraryCheckSection.noLyrics => l.lcheckNoLyricsSub,
    LibraryCheckSection.missing => l.lcheckMissingSub,
    LibraryCheckSection.duplicates => l.lcheckDuplicatesSub(count),
    LibraryCheckSection.lowQuality => l.lcheckLowQualitySub,
    LibraryCheckSection.broken => l.lcheckBrokenSub,
    LibraryCheckSection.unavailable => l.lcheckUnavailableSub,
  };

  String rule(AppLocalizations l) => switch (this) {
    LibraryCheckSection.nothingFound => l.lcheckNothingFoundRule,
    LibraryCheckSection.missingTags => l.lcheckMissingTagsRule,
    LibraryCheckSection.noCover => l.lcheckNoCoverRule,
    LibraryCheckSection.noLyrics => l.lcheckNoLyricsRule,
    LibraryCheckSection.missing => l.lcheckMissingRule,
    LibraryCheckSection.duplicates => l.lcheckDuplicatesRule,
    LibraryCheckSection.lowQuality => l.lcheckLowQualityRule,
    LibraryCheckSection.broken => l.lcheckBrokenRule,
    LibraryCheckSection.unavailable => l.lcheckUnavailableRule,
  };

  String empty(AppLocalizations l) => switch (this) {
    LibraryCheckSection.nothingFound => l.lcheckNothingFoundEmpty,
    LibraryCheckSection.missingTags => l.lcheckMissingTagsEmpty,
    LibraryCheckSection.noCover => l.lcheckNoCoverEmpty,
    LibraryCheckSection.noLyrics => l.lcheckNoLyricsEmpty,
    LibraryCheckSection.missing => l.lcheckMissingEmpty,
    LibraryCheckSection.duplicates => l.lcheckDuplicatesEmpty,
    LibraryCheckSection.lowQuality => l.lcheckLowQualityEmpty,
    LibraryCheckSection.broken => l.lcheckBrokenEmpty,
    LibraryCheckSection.unavailable => l.lcheckUnavailableEmpty,
  };
}
