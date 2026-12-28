import 'dart:async';
import 'dart:io';

import 'package:codecore/core/platform.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/exportify_zip.dart';
import 'package:codecore/ui/screens/import/import_intro_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:archive/archive.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

base class _Picked extends PlatformFile {
  _Picked(this._path);
  final String _path;
  @override
  String get name => 'file';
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
  _Picker(this.files);
  final Future<List<PlatformFile>> Function() files;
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
  }) => files();
}

void _pickPath(String path) => FilePickerPlatform.instance = _Picker(() async => [_Picked(path)]);

void main() {
  // No downloads folder lookup on the host.
  setUp(() => debugIsDesktopOverride = false);
  tearDown(() => debugIsDesktopOverride = null);

  Future<void> pumpPage(Harness h, WidgetTester t, {bool portalMissing = false, double textScale = 1}) =>
      h.pump(t, ImportIntroPage(portalMissing: () async => portalMissing), textScale: textScale);

  /// Taps «Scegli file» and lets the real file reads finish, until [done].
  Future<void> pick(WidgetTester t, bool Function() done) async {
    await t.tap(find.text('Scegli file'));
    await t.pump();
    await pumpUntil(t, done, reason: 'the picked file was read');
  }

  testWidgets('idle: the file card, the three steps and no error', (t) async {
    final h = await Harness.create(t);
    await pumpPage(h, t);
    expect(find.text('Hai già il file?'), findsOneWidget);
    expect(find.text('Scegli file'), findsOneWidget);
    expect(find.textContaining('Get Started'), findsOneWidget);
    expect(find.textContaining('Export All'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsNothing);
    await h.dispose(t);
  });

  testWidgets('reading: the button is off and says so', (t) async {
    final gate = Completer<List<PlatformFile>>();
    FilePickerPlatform.instance = _Picker(() => gate.future);
    final h = await Harness.create(t);
    await pumpPage(h, t);
    await t.tap(find.text('Scegli file'));
    await t.pump();
    expect(find.text('Leggo il file…'), findsOneWidget);
    expect(t.widget<ButtonStyleButton>(find.ancestor(
      of: find.text('Leggo il file…'),
      matching: find.bySubtype<ButtonStyleButton>(),
    )).enabled, isFalse);
    gate.complete(const []);
    await t.pump();
    expect(find.text('Scegli file'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('each error shows inside the card as a live region', (t) async {
    final dir = tempDir();
    final big = File('${dir.path}/big.csv')..writeAsBytesSync(Uint8List(6 * 1024 * 1024));
    final odd = File('${dir.path}/odd.csv')..writeAsStringSync('a,b\n1,2\n');
    final semantics = t.ensureSemantics();
    final h = await Harness.create(t);
    await pumpPage(h, t);
    for (final (path, message) in [
      (big.path, 'troppo grande'),
      (odd.path, 'Formato non riconosciuto'),
      ('${dir.path}/gone.csv', 'Impossibile leggere il file'),
    ]) {
      _pickPath(path);
      await pick(t, () => find.textContaining(message).evaluate().isNotEmpty);
      expect(t.getSemantics(find.textContaining(message)), isSemantics(isLiveRegion: true));
    }
    semantics.dispose();
    await h.dispose(t);
  });

  testWidgets('no file portal is said, and the picker is not opened', (t) async {
    FilePickerPlatform.instance = _Picker(() => fail('picker opened'));
    final h = await Harness.create(t);
    await pumpPage(h, t, portalMissing: true);
    await pick(t, () => find.text('Scegli file').evaluate().isNotEmpty);
    expect(find.textContaining('selettore file non risponde'), findsOneWidget);
    await h.dispose(t);
  });

  group('result to the flow', () {
    Object? result;
    var closed = false;

    /// Opened by [ImportIntroPage.show]; with [fakePortal] pushed directly, to skip the host check.
    Future<Harness> open(WidgetTester t, {bool fakePortal = false}) async {
      result = null;
      closed = false;
      final h = await Harness.create(t);
      await h.pump(
        t,
        Scaffold(
          body: Consumer(
            builder: (c, ref, _) => TextButton(
              onPressed: () async {
                result = fakePortal
                    ? await Navigator.of(c).push<Object>(
                        MaterialPageRoute(builder: (_) => ImportIntroPage(portalMissing: () async => false)),
                      )
                    : await ImportIntroPage.show(c, ref);
                closed = true;
              },
              child: const Text('apri'),
            ),
          ),
        ),
      );
      await t.tap(find.text('apri'));
      await t.pumpAndSettle();
      return h;
    }

    testWidgets('a CSV and a ZIP come back parsed', (t) async {
      final dir = tempDir();
      final csv = File('${dir.path}/Just_a_mood.csv')
        ..writeAsStringSync(File('test/fixtures/Just_a_mood.csv').readAsStringSync());
      final zip = File('${dir.path}/all.zip')
        ..writeAsBytesSync(ZipEncoder().encode(Archive()
          ..addFile(ArchiveFile.string('Just_a_mood.csv', csv.readAsStringSync()))));
      for (final (path, matcher) in [(csv.path, isA<ImportedPlaylist>()), (zip.path, isA<ExportifyZipResult>())]) {
        _pickPath(path);
        final h = await open(t, fakePortal: true);
        await pick(t, () => closed);
        await t.pumpAndSettle();
        expect(result, matcher);
        await h.dispose(t);
      }
    });

    testWidgets('back returns null', (t) async {
      final h = await open(t);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(closed, isTrue);
      expect(result, isNull);
      await h.dispose(t);
    });
  });

  testWidgets('360 wide with 200% text does not overflow', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await pumpPage(h, t, portalMissing: true, textScale: 2);
    await t.tap(find.text('Scegli file'));
    await t.pump(const Duration(milliseconds: 100));
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });
}
