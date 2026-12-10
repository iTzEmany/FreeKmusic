import 'package:flutter/services.dart';

/// The one error the Android channels (`codecore/audio`, `codecore/share`, `codecore/publish`)
/// surface to Dart; [code] is the Kotlin `result.error` code (`bad_args`, `no_output`, `io`, ...).
class AndroidChannelException implements Exception {
  const AndroidChannelException(this.method, this.code, this.message);
  final String method;
  final String code;
  final String? message;

  @override
  String toString() => 'AndroidChannelException($method, $code, $message)';
}

/// `invokeMethod` that turns a [PlatformException] into an [AndroidChannelException].
Future<T?> invokeAndroid<T>(MethodChannel channel, String method, [Object? args]) async {
  try {
    return await channel.invokeMethod<T>(method, args);
  } on PlatformException catch (e) {
    throw AndroidChannelException(method, e.code, e.message);
  }
}
