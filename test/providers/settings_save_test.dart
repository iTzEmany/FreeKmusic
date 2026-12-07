import 'dart:io';

import 'package:codecore/data/settings/json_file_store.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/settings_save.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FlakyStore extends MemoryKeyValueStore {
  bool failing = true;

  @override
  Future<bool> setString(String key, String value) async {
    if (failing) throw const FileSystemException('disk full');
    return super.setString(key, value);
  }
}

void main() {
  test('F-1109 a failed write of the trusted devices raises the warning; the next good one clears it', () async {
    final kv = _FlakyStore();
    final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore.withStore(kv))]);
    addTearDown(c.dispose);
    final seen = <bool>[];
    c.listen(settingsSaveFailedProvider, (_, v) => seen.add(v));
    const d = TrustedDevice(id: 'a', name: 'Phone', fingerprint: 'A1F3-09BC-1122-3344', pairedAt: 1);
    c.read(trustedDevicesProvider.notifier).add(d);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(settingsSaveFailedProvider), isTrue);
    c.read(trustedDevicesProvider.notifier).revoke('a'); // second failure: still one warning
    await Future<void>.delayed(Duration.zero);
    kv.failing = false;
    c.read(trustedDevicesProvider.notifier).add(d); // the next change retries
    await Future<void>.delayed(Duration.zero);
    expect(seen, [true, false]);
  });

  test('F-1109 a settings change that cannot be written raises the warning', () async {
    final kv = _FlakyStore();
    final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore.withStore(kv))]);
    addTearDown(c.dispose);
    c.listen(settingsSaveFailedProvider, (_, _) {});
    c.read(settingsProvider.notifier).update((s) => s.copyWith(compactMode: true));
    await c.read(settingsProvider.notifier).flush();
    expect(c.read(settingsSaveFailedProvider), isTrue);
  });

  test('F-1109 the settings file tells when its write fails and when it recovers', () async {
    final dir = await Directory.systemTemp.createTemp('savefail');
    addTearDown(() => dir.delete(recursive: true));
    var fail = true;
    final store = await JsonFileStore.open(
      dir,
      debounce: Duration.zero,
      writer: (_) async {
        if (fail) throw const FileSystemException('disk full');
      },
    );
    await store.setBool('a', true);
    await store.flush();
    expect(store.saveFailed.value, isTrue);
    fail = false;
    await store.flush(force: true);
    expect(store.saveFailed.value, isFalse);
    await store.close();
  });

  group('desktop file bridge', () {
    late JsonFileStore store;
    late Directory dir;
    var fail = true;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('savebridge');
      fail = true;
      store = await JsonFileStore.open(
        dir,
        debounce: Duration.zero,
        writer: (_) async {
          if (fail) throw const FileSystemException('disk full');
        },
      );
      desktopSettingsFile = store;
    });
    tearDown(() async {
      desktopSettingsFile = null;
      await store.close();
      await dir.delete(recursive: true);
    });

    test('the flag follows the file, and the listener goes with the provider', () async {
      final c = ProviderContainer();
      c.listen(settingsSaveFailedProvider, (_, _) {});
      expect(c.read(settingsSaveFailedProvider), isFalse);
      await store.setBool('a', true);
      await store.flush();
      expect(c.read(settingsSaveFailedProvider), isTrue);
      fail = false;
      await store.flush(force: true);
      expect(c.read(settingsSaveFailedProvider), isFalse);
      c.dispose();
      fail = true;
      await store.setBool('b', true);
      await store.flush(); // would throw "disposed" if the listener were still attached
      expect(store.saveFailed.value, isTrue);
    });

    test('a good in-memory write does not clear a failing file', () async {
      final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore.withStore(MemoryKeyValueStore()))]);
      addTearDown(c.dispose);
      c.listen(settingsSaveFailedProvider, (_, _) {});
      c.read(settingsProvider.notifier).update((s) => s.copyWith(compactMode: true));
      await store.setBool('a', true);
      await store.flush();
      expect(c.read(settingsSaveFailedProvider), isTrue);
      c.read(settingsProvider.notifier).update((s) => s.copyWith(compactMode: false));
      await c.read(settingsProvider.notifier).flush();
      expect(c.read(settingsSaveFailedProvider), isTrue);
    });
  });

  test('a store that refuses a key (false) is reported by writeSettings and raises the warning', () async {
    final kv = _RefusingStore();
    final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(SettingsStore.withStore(kv))]);
    addTearDown(c.dispose);
    expect(await SettingsStore.withStore(kv).writeSettings(const AppSettings().copyWith(compactMode: true)), isFalse);
    c.listen(settingsSaveFailedProvider, (_, _) {});
    c.read(settingsProvider.notifier).update((s) => s.copyWith(compactMode: true));
    await c.read(settingsProvider.notifier).flush();
    expect(c.read(settingsSaveFailedProvider), isTrue);
  });
}

class _RefusingStore extends MemoryKeyValueStore {
  @override
  Future<bool> setBool(String key, bool value) async => false;
}
