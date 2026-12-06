import 'package:flutter/services.dart';

/// MediaStore refused to create the backup entry in Music/FreeKmusic/Backup (D-883): the caller
/// falls back to Documents/FreeKmusic.
class BackupStoreRefused implements Exception {
  const BackupStoreRefused(this.message);
  final String message;
  @override
  String toString() => 'BackupStoreRefused: $message';
}

/// Android 11+: the weekly zips in `Music/FreeKmusic/Backup`, written and listed through
/// MediaStore (`codecore/backupstore`); only this app's own entries are seen.
class BackupStore {
  BackupStore({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('codecore/backupstore');
  final MethodChannel _channel;

  /// Copies the finished zip [src] in as [name]. A refused insert is a [BackupStoreRefused].
  Future<void> publish(String src, String name) async {
    try {
      await _channel.invokeMethod<void>('publish', {'path': src, 'name': name});
    } on PlatformException catch (e) {
      if (e.code == 'refused') throw BackupStoreRefused(e.message ?? '');
      rethrow;
    }
  }

  Future<List<String>> list() async => (await _channel.invokeListMethod<String>('list')) ?? const [];

  Future<void> delete(String name) => _channel.invokeMethod<void>('delete', {'name': name});
}
