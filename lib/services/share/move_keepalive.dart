import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../android/android_channels.dart';

/// Keeps the Android process alive (foreground service + WifiLock) while a move runs (R-376, R133).
/// Both sides call [start] at the beginning and [stop] on every exit; both are idempotent, and a no-op off Android.
class MoveKeepAlive {
  MoveKeepAlive({bool? isAndroid}) : _android = isAndroid ?? Platform.isAndroid;

  static const _channel = MethodChannel('codecore/share');
  final bool _android;
  bool _on = false;

  bool get active => _on;

  /// [title]/[text]/[disable] are the localized notification strings («Trasloco in corso»).
  Future<void> start({String title = 'FreeKmusic', String text = '', String disable = 'Stop'}) async {
    if (!_android || _on) return;
    _on = true;
    await _invoke('startMove', {'title': title, 'text': text, 'disable': disable});
  }

  Future<void> stop() async {
    if (!_android || !_on) return;
    _on = false;
    await _invoke('stopMove');
  }

  Future<void> _invoke(String method, [Map<String, Object?>? args]) async {
    try {
      await invokeAndroid<void>(_channel, method, args);
    } on AndroidChannelException catch (e, st) {
      AppLog.w('move keep-alive $method failed', e, st);
    }
  }
}

final moveKeepAliveProvider = Provider<MoveKeepAlive>((ref) {
  final k = MoveKeepAlive();
  ref.onDispose(() => k.stop());
  return k;
});
