import 'dart:ui' show Locale;

import 'app_localizations.dart';

/// The strings of [code] for code that runs outside the widget tree; an unsupported code falls back to Italian.
AppLocalizations l10nFor(String code) => lookupAppLocalizations(
      Locale(AppLocalizations.supportedLocales.any((l) => l.languageCode == code) ? code : 'it'),
    );

/// The app language for code that starts before the provider graph: the store's value until [bind],
/// then the live state (the store lags 400 ms behind a change).
class LiveLanguage {
  LiveLanguage(this._stored);

  final String Function() _stored;
  String Function()? _live;

  void bind(String Function() live) => _live = live;

  String call() => (_live ?? _stored)();
}
