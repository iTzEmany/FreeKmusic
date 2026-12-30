// Rows already saved must keep reading as they do today (269.1). Pruning at 30 days and `clear()` are
// covered by test/data/activity_log_repository_test.dart.
import 'package:codecore/ui/widgets/day_label.dart' show dayLabel;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/activity_log_repository.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/ui/screens/activity/activity_log_entry.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../support/temp_dir.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('it'));
  setUpAll(initializeDateFormatting);

  group('«Oggi» and «Ieri» on a given now', () {
    // Local calendar days: run also with TZ=Europe/Rome (DST: last Sunday of March and October).
    for (final now in [
      DateTime(2026, 6, 10, 23, 59),
      DateTime(2026, 6, 10),
      DateTime(2027),
      DateTime(2026, 3, 29, 3, 30),
      DateTime(2026, 3, 30),
      DateTime(2026, 10, 25, 2, 30),
      DateTime(2026, 10, 26),
    ]) {
      test('$now', () {
        String label(DateTime day) => dayLabel(l, 'it', day, now);
        expect(label(DateTime(now.year, now.month, now.day)), 'Oggi');
        expect(label(DateTime(now.year, now.month, now.day - 1)), 'Ieri');
        expect(label(DateTime(now.year, now.month, now.day - 2)), isNot(anyOf('Oggi', 'Ieri')));
      });
    }
  });

  test('a row of every kind reads as today', () async {
    final db = track(AppDatabase(NativeDatabase(tempFile('log.db'))));
    final repo = ActivityLogRepository(db);
    final expected = <(String, String)>[];
    var at = 1000;
    Future<void> row(String kind, String title, String sub, {String? detail, int failed = 0}) async {
      await repo.add(at: at--, kind: kind, name: 'N', done: 3, total: 3, failed: failed != 0, detail: detail);
      expected.add((title, sub));
    }

    await row('scan', 'Libreria aggiornata', 'Controllate tutte le cartelle.');
    await row('enrich', 'Arricchimento finito', '');
    await row('download', 'Brano scaricato', 'N');
    await row('download', 'Download non riuscito', 'N', failed: 1);
    await row('transfer', 'Brani inviati', 'N');
    await row('cleanup', 'Doppioni cercati', 'Confrontati i brani della libreria.');
    // Changed by 270.8
    await row('releases', 'Nuove uscite controllate', 'Cercate le nuove uscite degli artisti che segui.');
    await row('secondOpinion', 'Secondo parere da YouTube Music', 'Controllati i brani incerti.');
    await row('podcastRefresh', 'Podcast aggiornati', '');
    await row('radio', 'Radio controllate', '');
    await row('enrichBackground', 'Testi e copertine aggiunti', 'Completamento in sottofondo.');
    await row('genreReread', 'Generi dei brani riletti', 'Letti i tag dei brani per trovare tutti i generi.');
    await row('artistCountries', 'Paesi degli artisti cercati', 'Cercato il paese d’origine degli artisti della libreria.');
    await row('ytDlp', l.activityYtDlp, '');
    await row('playbackFailed', 'Riproduzione non riuscita', l.logPlayFailedSub('N', l.reasonNotInLibrary),
        detail: '{"reason":"notInLibrary"}', failed: 1);
    await row('backup', 'Backup automatico', 'Salvato nella cartella scelta.');
    await row('vanished', 'Brano sostituito: N', '');
    await row('offline', l.offlineSection, '');
    await row('measure', 'Ritmo e intensità', '');
    for (final (event, title, sub) in [
      ('completed', 'Playlist «N» importata', ''),
      ('planned', 'Playlist «N» pronta', l.csvImportPlanned),
      ('rateLimited', 'Importazione rallentata da YouTube', 'YouTube ha chiesto di rallentare.'),
      ('network', 'Importazione non riuscita', 'Rete non disponibile.'),
      ('toolMissing', 'Importazione non riuscita', 'Manca il componente per scaricare da YouTube.'),
      ('toolOutdated', 'Importazione non riuscita', 'Il componente per scaricare da YouTube è troppo vecchio.'),
      // Changed by 269.9: the sentence is impersonal.
      ('failing', 'Importazione in pausa', 'Troppi errori di fila: è stata messa in pausa.'),
    ]) {
      await row('import', title, sub, detail: '{"event":"$event"}', failed: event == 'completed' || event == 'planned' ? 0 : 1);
    }
    await row('correction', 'Titolo e artista corretti', '', detail: '{"old":{"title":"a"},"new":{"title":"b"}}');
    await row('correction', 'Correzione salvata, file non aggiornato', 'N', detail: '{"trackId":1,"file":"readOnly"}', failed: 1);

    final entries = [for (final r in await repo.page(limit: 100)) LogEntry.fromRow(r)];
    final read = [for (final e in entries) logText(l, e)];
    expect([for (final t in read) (t.title, t.detail)], expected);
    expect({for (final e in entries) if (e.item != null) e.item!.kind}, ActivityKind.values.toSet()..remove(ActivityKind.import)); // `import` rows are the event lines
  });

  test('two finished downloads of a day make one row, the failed ones stay alone', () {
    final at = DateTime(2026, 11, 5, 12);
    LogEntry dl(int id, {bool failed = false}) => LogEntry(
        id: id, at: at, item: ActivityItem(kind: ActivityKind.download, key: 'k$id', name: 'S', running: false, failed: failed));
    // Changed by 269.4: `groupLog` became `groupLogSections`.
    final rows = groupLogSections([dl(1), dl(2, failed: true), dl(3), dl(4, failed: true)], LogArea.all).days.single.rows;
    expect(rows.map((r) => r.group.length), [2, 0, 0]);
  });
}
