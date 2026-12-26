import 'package:codecore/data/repositories/backup_merge.dart';
import 'package:codecore/l10n/app_localizations_it.dart';
import 'package:codecore/providers/nav_providers.dart' show searchHasMusicProvider;
import 'package:codecore/providers/app_restart_provider.dart';
import 'package:codecore/services/restart/app_restart.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/ui/screens/playlists/export_dialog.dart';
import 'package:codecore/ui/screens/settings/merge_report_dialog.dart';
import 'package:codecore/ui/screens/settings/restore_dialog.dart';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/settings_groups.dart';

class _FakeRestart implements AppRestart {
  _FakeRestart(this.result, {this.throws = false});
  final bool result;
  final bool throws;
  int calls = 0;
  int quits = 0;
  @override
  Future<void> quit() async => quits++;
  @override
  Future<bool> restart() async {
    calls++;
    if (throws) throw StateError('no channel');
    return result;
  }
}

Future<void> _open(WidgetTester tester, Harness h, void Function(BuildContext, WidgetRef) go,
    List<Override> extra) async {
  await h.pump(
    tester,
    Consumer(builder: (c, ref, _) => TextButton(onPressed: () => go(c, ref), child: const Text('open'))),
    extraOverrides: extra,
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

base class _Picked extends PlatformFile {
  _Picked(this._path);
  final String _path;
  @override
  String get name => 'b.zip';
  @override
  String? get path => _path;
  @override
  Uri get uri => Uri.file(_path);
  @override
  get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => null;
  @override
  Future<int?> length() async => null;
  @override
  Future<Uint8List> readAsBytes() => File(_path).readAsBytes();
  @override
  Stream<Uint8List> readAsByteStream() => throw UnimplementedError();
}

class _Picker extends FilePickerPlatform {
  _Picker(this.path);
  final String path;
  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool? withData,
    bool? withReadStream,
    bool lockParentWindow = false,
    bool readSequential = false,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [_Picked(path)];
}

void main() {
  testWidgets('a backup of a newer app says «aggiorna l’app», a foreign zip says «non è un backup»', (tester) async {
    final dir = tempDir();
    String zip(String name, String manifest) {
      final a = Archive()..addFile(ArchiveFile.string('manifest.json', manifest));
      final f = File('${dir.path}/$name.zip')..writeAsBytesSync(ZipEncoder().encode(a));
      return f.path;
    }

    final l = AppLocalizationsIt();
    final h = await Harness.create(tester);
    await h.pump(tester, Scaffold(body: ListView(children: backupTiles)));
    for (final (manifest, msg) in [
      ('{"backupFormat": 99}', l.restoreNewerApp),
      ('{"backupFormat": 1, "schemaVersion": 99999}', l.restoreNewerApp),
      ('not json', l.restoreNotBackup),
    ]) {
      FilePickerPlatform.instance = _Picker(zip('z${manifest.length}', manifest));
      await tester.tap(find.text(l.backupRestore));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500))); // real file reads
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300)); // the snackbar is in, not yet timed out
      expect(find.text(msg), findsOneWidget, reason: manifest);
      await tester.pump(const Duration(seconds: 5));
    }
    await h.dispose(tester);
  });

  testWidgets('restart started: the app is restarted, no «close and reopen» text', (tester) async {
    final h = await Harness.create(tester);
    final fake = _FakeRestart(true);
    await _open(tester, h, showRestartDialog, [appRestartProvider.overrideWithValue(fake)]);
    expect(fake.calls, 1);
    expect(find.textContaining('si riavvia'), findsOneWidget);
    expect(find.textContaining('chiudi l’app'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await h.dispose(tester);
  });

  testWidgets('restart not possible: the fallback text and a button that quits the app', (tester) async {
    final h = await Harness.create(tester);
    final fake = _FakeRestart(false);
    await _open(tester, h, showRestartDialog, [appRestartProvider.overrideWithValue(fake)]);
    expect(find.textContaining('chiudi l’app'), findsOneWidget);
    await tester.tap(find.text('Chiudi'));
    await tester.pump();
    expect(fake.quits, 1);
    await h.dispose(tester);
  });

  testWidgets('restart started but the process lives on after 5 s: the fallback', (tester) async {
    final h = await Harness.create(tester);
    await _open(tester, h, showRestartDialog, [appRestartProvider.overrideWithValue(_FakeRestart(true))]);
    expect(find.textContaining('chiudi l’app'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('chiudi l’app'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('restart that throws: the fallback text', (tester) async {
    final h = await Harness.create(tester);
    await _open(tester, h, showRestartDialog, [appRestartProvider.overrideWithValue(_FakeRestart(false, throws: true))]);
    expect(find.textContaining('chiudi l’app'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a tap outside does not close the restart dialog', (tester) async {
    final h = await Harness.create(tester);
    await _open(tester, h, showRestartDialog, [appRestartProvider.overrideWithValue(_FakeRestart(true))]);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('si riavvia'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await h.dispose(tester);
  });

  testWidgets('backup tiles: import row and export dialog', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(tester, Scaffold(body: ListView(children: const [...backupTiles, ...playlistFileTiles])));
    expect(find.text('Importa playlist'), findsOneWidget);
    await tester.tap(find.text('Esporta playlist'));
    await tester.pumpAndSettle();
    expect(find.byType(ExportDialog), findsOneWidget);
    await h.dispose(tester);
  });

  group('not found', () {
    String? clip;
    setUp(() {
      clip = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'Clipboard.setData') clip = (c.arguments as Map)['text'] as String?;
        return null;
      });
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    final report = MergeReport()
      ..notFound.addAll(const [
        MissingTrack(title: 'Uno', artist: 'A'),
        MissingTrack(title: 'Due', artist: ''),
        MissingTrack(title: 'Tre'),
      ]);

    testWidgets('one row each with «Cerca online»; no artist: the title alone', (tester) async {
      final sem = tester.ensureSemantics();
      final h = await Harness.create(tester);
      await _open(tester, h, (c, _) => showMergeReport(c, report), const []);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(find.text('Cerca online'), findsNWidgets(3));
      expect(find.text('Uno'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Due'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Cerca online: Uno')), findsOneWidget);
      sem.dispose();
      await h.dispose(tester);
    });

    testWidgets('without Music there is no «Cerca online»', (tester) async {
      final h = await Harness.create(tester);
      await _open(tester, h, (c, _) => showMergeReport(c, report), [searchHasMusicProvider.overrideWithValue(false)]);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(find.text('Cerca online'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('«Copia elenco» copies every row', (tester) async {
      final h = await Harness.create(tester);
      await _open(tester, h, (c, _) => showMergeReport(c, report), const []);
      await tester.tap(find.text('Copia elenco'));
      await tester.pump();
      expect(clip, 'Uno - A\nDue\nTre');
      await h.dispose(tester);
    });

    testWidgets('«Cerca online» copies the list, closes, tells and prefills «artista titolo»', (tester) async {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        Scaffold(body: Consumer(builder: (c, ref, _) => TextButton(onPressed: () => showMergeReport(c, report), child: const Text('open')))),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerca online').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(clip, 'Uno - A\nDue\nTre');
      expect(find.text('Elenco copiato negli appunti'), findsOneWidget);
      expect(ProviderScope.containerOf(tester.element(find.text('open'))).read(searchPrefillProvider), 'A Uno');
      await h.dispose(tester);
    });
  });
}
