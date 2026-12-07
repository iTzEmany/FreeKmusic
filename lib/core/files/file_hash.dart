import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

/// Lowercase hex SHA-256 of the file at [path], read as a stream (never the whole file in memory).
Future<String> sha256OfFile(String path) async => (await sha256.bind(File(path).openRead()).first).toString();

/// [sha256OfFile] in another isolate, so hashing a big FLAC does not stall the UI thread.
Future<String> sha256OfFileInIsolate(String path) => Isolate.run(() => sha256OfFile(path));
