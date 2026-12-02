import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'cc_sheet.dart';

/// The «Offline» row of a playlist menu: a check when the playlist is kept Offline (D-790), said aloud too.
CcAction<T> offlineMenuAction<T>(AppLocalizations l, bool on, T value) => CcAction(
  icon: Icons.offline_pin_outlined,
  label: l.offlineSection,
  value: value,
  selected: on,
  semanticsLabel: on ? l.offlineMenuOn : l.offlineMenuOff,
);
