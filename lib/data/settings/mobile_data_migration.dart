import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';

/// Moves the four old mobile-data switches (1.9.0, opposite polarity) into the new keys (D-863, F-1017) without changing
/// what uses mobile data: each exception takes the old value, and the general switch is on only when all four allow it.
/// Rule: it runs BEFORE the old keys are pruned and is guarded by the backup-only marker [mobileDataMigratedKey], so an old
/// key that survives a failed prune never overwrites the user's newer choices at a later start. [only] (a restore) = the old
/// keys the backup carries and that no new key of the same backup overrides: only those change, every other function keeps what
/// the device allowed (a general switch that was on turns into four exceptions that are on). A wrongly typed old key counts as
/// absent (its old default). Returns false when it failed midway (the caller must then keep the old keys); never throws.
Future<bool> migrateMobileData(SharedPreferences prefs, {Set<String>? only}) async {
  // (old key, new exception key, default of the exception, old key has the opposite polarity)
  const pairs = [
    ('prefetchOnMobile', 'mobileData.prefetch', true, false),
    ('enrichOnMetered', 'mobileData.enrich', false, false),
    ('shufflePlusUnmeteredOnly', 'mobileData.suggestions', false, true),
    ('releasesUnmeteredOnly', 'mobileData.releases', true, true),
  ];
  try {
    if (!pairs.any((p) => prefs.containsKey(p.$1))) return true;
    if (only == null && prefs.getBool(mobileDataMigratedKey) == true) return true;
    if (only != null && only.isEmpty) {
      await prefs.setBool(mobileDataMigratedKey, true); // new keys won: the old ones are only to be pruned
      return true;
    }
    final general = prefs.get('mobileData') == true;
    final eff = <bool>[];
    for (final (o, n, def, inverted) in pairs) {
      final v = prefs.get(o);
      final nv = prefs.get(n);
      eff.add(prefs.containsKey(o) && (only?.contains(o) ?? true)
          ? (v is bool ? v != inverted : def)
          : general || (nv is bool ? nv : def));
    }
    for (var i = 0; i < pairs.length; i++) {
      await prefs.setBool(pairs[i].$2, eff[i]);
    }
    await prefs.setBool('mobileData', eff.every((e) => e));
    await prefs.setBool(mobileDataMigratedKey, true);
    return true;
  } on Object catch (e, st) {
    AppLog.w('mobile data migration failed', e, st);
    return false;
  }
}

/// Backup-only marker: the old mobile-data keys were already moved into `mobileData.*` (see [migrateMobileData]).
const mobileDataMigratedKey = 'mobileData.migrated';
