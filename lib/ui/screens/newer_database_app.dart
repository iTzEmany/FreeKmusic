import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Shown instead of the app when the database was written by a newer version (D-892): nothing else starts,
/// so nothing writes to the file.
class NewerDatabaseApp extends StatelessWidget {
  const NewerDatabaseApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) {
        final l = AppLocalizations.of(context);
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.update, size: 48),
                    const SizedBox(height: 16),
                    Text(l.newerDatabaseTitle, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(l.newerDatabaseBody, textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
