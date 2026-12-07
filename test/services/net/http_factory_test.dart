import 'package:codecore/services/net/http_factory.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults: 8 s connect, 15 s receive, no UA, Dio status check', () {
    final o = newDio().options;
    expect(o.connectTimeout, const Duration(seconds: 8));
    expect(o.receiveTimeout, const Duration(seconds: 15));
    expect(o.headers.containsKey('User-Agent'), isFalse);
    expect(o.validateStatus(404), isFalse);
    expect(o.validateStatus(200), isTrue);
    expect(o.followRedirects, isTrue);
    expect(o.responseType, ResponseType.json);
  });

  test('overrides, UA, any status, plain, no redirects', () {
    final o = newDio(
      connect: const Duration(seconds: 30),
      receive: const Duration(minutes: 1),
      userAgent: 'x/1',
      validateStatus: acceptAnyStatus,
      responseType: ResponseType.plain,
      followRedirects: false,
    ).options;
    expect(o.connectTimeout, const Duration(seconds: 30));
    expect(o.receiveTimeout, const Duration(minutes: 1));
    expect(o.headers['User-Agent'], 'x/1');
    expect(o.validateStatus(500), isTrue);
    expect(o.responseType, ResponseType.plain);
    expect(o.followRedirects, isFalse);
  });

  test('a null timeout means none', () {
    final o = newDio(connect: const Duration(seconds: 5), receive: null).options;
    expect(o.connectTimeout, const Duration(seconds: 5));
    expect(o.receiveTimeout, isNull);
  });

  test('apiUserAgent is the app identity', () {
    expect(newDio(userAgent: apiUserAgent).options.headers['User-Agent'], startsWith('FreeKmusic/'));
  });

  test('cloneDio keeps the options and overrides the receive timeout', () {
    final base = newDio(userAgent: 'x/1', validateStatus: acceptAnyStatus);
    final c = cloneDio(base, receive: const Duration(minutes: 10));
    expect(c.options.connectTimeout, const Duration(seconds: 8));
    expect(c.options.receiveTimeout, const Duration(minutes: 10));
    expect(c.options.headers['User-Agent'], 'x/1');
    expect(cloneDio(base).options.receiveTimeout, const Duration(seconds: 15));
  });
}
