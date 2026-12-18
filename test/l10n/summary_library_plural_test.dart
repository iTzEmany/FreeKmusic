import 'package:codecore/l10n/app_localizations_fr.dart';
import 'package:codecore/l10n/app_localizations_pt.dart';
import 'package:flutter_test/flutter_test.dart';

// fr and pt count 0 as «one», so `=1{…}` alone showed «1» for 0.
void main() {
  test('French: zero is shown as 0, one as 1', () {
    final l = AppLocalizationsFr();
    expect(l.summaryLibrary(0, 0), '0 dossier, 0 titre');
    expect(l.summaryLibrary(1, 1), '1 dossier, 1 titre');
    expect(l.summaryLibrary(3, 5), '3 dossiers, 5 titres');
  });

  test('Portuguese: zero is shown as 0, one as 1', () {
    final l = AppLocalizationsPt();
    expect(l.summaryLibrary(0, 0), '0 pasta, 0 faixa');
    expect(l.summaryLibrary(1, 1), '1 pasta, 1 faixa');
    expect(l.summaryLibrary(3, 5), '3 pastas, 5 faixas');
  });
}
