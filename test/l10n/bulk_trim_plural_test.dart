import 'package:codecore/l10n/app_localizations_fr.dart';
import 'package:codecore/l10n/app_localizations_pt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // fr and pt treat 0 as «one»: the «1 ...» text must only appear for exactly 1.
  test('bulkTrimResult says 0, not 1, in fr and pt', () {
    expect(AppLocalizationsFr().bulkTrimResult(0, 3), '0 coupés, 3 ignorés');
    expect(AppLocalizationsPt().bulkTrimResult(0, 3), '0 cortadas, 3 ignoradas');
    expect(AppLocalizationsFr().bulkTrimResult(1, 1), '1 coupé, 1 ignoré');
  });
}
