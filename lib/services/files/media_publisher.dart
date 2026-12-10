import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/paths.dart';
import '../../core/platform.dart';
import '../../core/storage_volumes.dart';
import '../android/android_channels.dart';
import '../tags/tag_backups.dart';

const _workDirName = 'download-work';

/// Android downloads are made in a private work folder (yt-dlp and the tag
/// writer need a real path) and published to `Music/FreeKmusic` afterwards.
Future<Directory> downloadWorkDir() async =>
    Directory(p.join(await appSupportDir(), _workDirName)).create(recursive: true);

/// Tests set the Android API level instead of asking the channel.
@visibleForTesting
int? debugAndroidSdk;
int? _sdk;

/// D-567: MediaStore publishing only from Android 11 (API 30); below, downloads
/// stay in the app folder as in 1.5.1.
Future<bool> publishesToMediaStore({MethodChannel channel = const MethodChannel('codecore/publish')}) async {
  if (!isAndroid) return false;
  final sdk = debugAndroidSdk ?? (_sdk ??= await channel.invokeMethod<int>('sdk') ?? 0);
  return sdk >= 30;
}

/// A MediaStore rewrite failed after it may have started: the destination can be damaged.
class DamagedDestinationException extends FileSystemException {
  const DamagedDestinationException(super.message, super.path);
}

class MediaPublisher {
  /// [volume]: the download location setting; an SD one publishes on that volume.
  MediaPublisher({MethodChannel? channel, this.volume}) : _channel = channel ?? const MethodChannel('codecore/publish');
  final MethodChannel _channel;
  final Future<String> Function()? volume;

  /// Copies [path] into the public folder through MediaStore (keeping its
  /// subfolder under the work folder), deletes the work copy and returns the
  /// final path. Where nothing is published: [path] itself.
  Future<String> publish(String path) async {
    if (!await publishesToMediaStore(channel: _channel)) return path;
    final parts = p.split(p.dirname(path));
    final i = parts.lastIndexOf(_workDirName);
    final subdir = i < 0 ? '' : parts.sublist(i + 1).join('/');
    final vol = mediaVolumeOf(await volume?.call() ?? '');
    final out = await invokeAndroid<String>(_channel, 'publish', {
      'path': path,
      'subdir': subdir,
      'volume': ?vol,
    });
    if (out == null) throw const FileSystemException('publish returned no path');
    try {
      await File(path).delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('work copy not removed: $path', e, st);
    }
    return out;
  }

  /// Writes a copy of [src] at [dest] (same folder in Music, same name) through MediaStore:
  /// the app cannot create files in the music folders itself. Null: not applicable (below
  /// Android 11, or [dest] outside Music), so the caller writes with dart:io. A clash or a
  /// failure is a [FileSystemException]; the file is then not there.
  Future<String?> publishAs(String src, String dest) async {
    if (!await publishesToMediaStore(channel: _channel) || !_inMusic(dest)) return null;
    final sd = sdRootOf(dest);
    final music = p.join(sd ?? kAndroidPrimaryRoot, 'Music');
    final rel = p.relative(p.dirname(dest), from: music);
    try {
      final out = await _channel.invokeMethod<String>('publishAt', {
        'path': src,
        'rel': rel == '.' ? '' : rel,
        'name': p.basename(dest),
        'volume': ?mediaVolumeOf(dest),
      });
      if (out == null) throw FileSystemException('publish returned no path', dest);
      return out;
    } on PlatformException catch (e) {
      throw FileSystemException('MediaStore publish failed: ${e.message}', dest);
    }
  }

  /// Rewrites the public file [dest] with [src] through MediaStore (a rename
  /// is refused there). False: [dest] is not an entry of this app, so the
  /// caller must use a plain rename. A failure is a [FileSystemException].
  Future<bool> replace(String dest, String src) async {
    try {
      final vol = mediaVolumeOf(dest);
      return await _channel.invokeMethod<bool>('replace', {'path': dest, 'src': src, 'volume': ?vol}) ?? false;
    } on PlatformException catch (e) {
      // `no_output` / `io`: the rewrite may have started, so [dest] may be truncated.
      if (e.code == 'no_output' || e.code == 'io') throw DamagedDestinationException('MediaStore replace failed: ${e.message}', dest);
      throw FileSystemException('MediaStore replace failed: ${e.message}', dest);
    }
  }
}

/// Installs a tagged copy [src] over [dest]: through MediaStore for the app's
/// own files in the public Music folder, internal or SD (Android 11+), else [installFile].
Future<void> installTagged(String src, String dest, {MediaPublisher? publisher}) async {
  if (await publishesToMediaStore() && _inMusic(dest) && await (publisher ?? MediaPublisher()).replace(dest, src)) {
    return;
  }
  await installFile(src, dest);
}

/// A path in the primary Music folder or in `Music` of an SD volume.
bool _inMusic(String path) {
  final sd = sdRootOf(path);
  return p.isWithin(p.join(kAndroidPrimaryRoot, 'Music'), path) || (sd != null && p.isWithin(p.join(sd, 'Music'), path));
}
