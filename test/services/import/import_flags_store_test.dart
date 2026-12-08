import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/services/import/import_flags_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('«scarica anche» is remembered per import and forgotten on request', () async {
    final kv = MemoryKeyValueStore();
    final flags = ImportFlagsStore(() async => kv);
    expect(await flags.wantsDownloadToo(1), isFalse);
    await flags.rememberDownloadToo(1);
    expect(await flags.wantsDownloadToo(1), isTrue);
    expect(await flags.wantsDownloadToo(2), isFalse);
    await flags.forgetDownloadToo(1);
    expect(await flags.wantsDownloadToo(1), isFalse);
    expect(kv.getBool('importDownloadToo.1'), isNull);
  });
}
