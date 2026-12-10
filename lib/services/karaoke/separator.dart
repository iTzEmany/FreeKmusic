import 'dart:async';

import 'package:flutter/services.dart';

import '../../core/app_log.dart';

/// The engine that splits [input] and writes the accompaniment WAV to [output].
abstract class Separator {
  /// Throws on failure; [SeparationCancelled] when [cancel] stopped it.
  Future<void> separate({
    required String input,
    required String output,
    required String voiceOutput,
    required String vocals,
    required String accompaniment,
    void Function(double fraction)? onProgress,
  });

  /// Writes [output] = [base] + [level] × [voice] (WAV files). Throws on failure.
  Future<void> mix({
    required String base,
    required String voice,
    required double level,
    required String output,
  });

  Future<void> cancel();
}

class SeparationCancelled implements Exception {
  const SeparationCancelled();
}

/// The Kotlin engine, over `codecore/separation`.
class ChannelSeparator implements Separator {
  ChannelSeparator([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('codecore/separation') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') {
        final f = (call.arguments as Map?)?['fraction'];
        if (f is num) _onProgress?.call(f.toDouble().clamp(0.0, 1.0));
      }
    });
  }

  final MethodChannel _channel;
  void Function(double)? _onProgress;

  @override
  Future<void> separate({
    required String input,
    required String output,
    required String voiceOutput,
    required String vocals,
    required String accompaniment,
    void Function(double fraction)? onProgress,
  }) async {
    _onProgress = onProgress;
    try {
      await _channel.invokeMethod<void>('separate', {
        'input': input,
        'output': output,
        'voiceOutput': voiceOutput,
        'vocals': vocals,
        'accompaniment': accompaniment,
      });
    } on PlatformException catch (e) {
      if (e.code == 'cancelled') throw const SeparationCancelled();
      rethrow;
    } finally {
      _onProgress = null;
    }
  }

  @override
  Future<void> mix({
    required String base,
    required String voice,
    required double level,
    required String output,
  }) => _channel.invokeMethod<void>('mix', {
    'base': base,
    'voice': voice,
    'level': level,
    'output': output,
  });

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException catch (e, st) {
      AppLog.w('separation: cancel failed', e, st);
    }
  }
}
