import 'dart:typed_data';

import 'package:codecore/services/jam/jam_guest.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every call with [status], no network.
class _Answers implements HttpClientAdapter {
  _Answers(this.status);
  final int status;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('', status);
  @override
  void close({bool force = false}) {}
}

void main() {
  for (final (status, outcome) in [(429, JamJoinOutcome.tooSoon), (409, JamJoinOutcome.busy)]) {
    test('a host answering $status is $outcome', () async {
      final host = JamHost(deviceId: 'me', deviceName: 'Me');
      final guest = JamGuest(
        local: host,
        dio: Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = _Answers(status),
      );
      expect(await guest.join(host: '10.0.0.2', port: 4000, ownDeviceId: 'me', ownName: 'Me', ownPort: 4001), outcome);
      await guest.dispose();
      host.dispose();
    });
  }
}
