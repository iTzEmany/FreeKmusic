import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../providers/library_health_providers.dart' show HealthCategory;

String healthLabel(AppLocalizations l, HealthCategory c) => switch (c) {
  HealthCategory.noCover => l.healthCatNoCover,
  HealthCategory.noLyrics => l.healthCatNoLyrics,
  HealthCategory.missingTags => l.healthCatMissingTags,
  HealthCategory.missing => l.healthCatMissing,
  HealthCategory.broken => l.healthCatBroken,
  HealthCategory.lowQuality => l.healthCatLowQuality,
  HealthCategory.unavailable => l.healthCatUnavailable,
  HealthCategory.duplicates => l.healthCatDuplicates,
};

/// «1.391» in the language of the app.
String healthNum(BuildContext context, int n) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(n);

/// Categories whose rows are picked and acted on in bulk (the others: low quality and duplicates have their own flow).
const healthEnrichable = {HealthCategory.noCover, HealthCategory.noLyrics, HealthCategory.missingTags};

/// Rows with no file (or no stream any more): the only ones «Togli dalla libreria» is offered for.
const healthRemovable = {HealthCategory.missing, HealthCategory.unavailable};
