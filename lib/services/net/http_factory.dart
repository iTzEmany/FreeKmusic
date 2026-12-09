import 'dart:io' show HttpClient, SecurityContext, X509Certificate;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'request_budget.dart' show apiUserAgent;

export 'request_budget.dart' show apiUserAgent;

const defaultConnectTimeout = Duration(seconds: 8);
const defaultReceiveTimeout = Duration(seconds: 15);

/// For services that read every status themselves (4xx/5xx are answers, not errors).
bool acceptAnyStatus(int? _) => true;

/// The one place a [Dio] is built (198.1). Defaults: 8 s connect, 15 s receive. A timeout passed as
/// `null` means «none»; unset options stay at Dio's own defaults. [userAgent] becomes the
/// `User-Agent` header (use [apiUserAgent] for the app's identity).
Dio newDio({
  Duration? connect = defaultConnectTimeout,
  Duration? receive = defaultReceiveTimeout,
  String? userAgent,
  ValidateStatus? validateStatus,
  ResponseType? responseType,
  bool? followRedirects,
}) => Dio(
  BaseOptions(
    connectTimeout: connect,
    receiveTimeout: receive,
    headers: userAgent == null ? null : {'User-Agent': userAgent},
    validateStatus: validateStatus,
    responseType: responseType,
    followRedirects: followRedirects ?? true,
  ),
);

/// A client with the options of [base] (a per-peer client with its own TLS check, see `LanClient`). With
/// [badCertificate] no system root is trusted, so the callback sees EVERY certificate (a CA-valid one cannot skip a pin).
/// The caller owns it and closes it.
Dio cloneDio(
  Dio base, {
  Duration? receive,
  Transformer? transformer,
  bool Function(X509Certificate cert, String host, int port)? badCertificate,
}) {
  final dio = Dio(base.options.copyWith(receiveTimeout: receive));
  if (transformer != null) dio.transformer = transformer;
  if (badCertificate != null) {
    dio.httpClientAdapter = IOHttpClientAdapter(createHttpClient: () => HttpClient(context: SecurityContext(withTrustedRoots: false))..badCertificateCallback = badCertificate);
  }
  return dio;
}
