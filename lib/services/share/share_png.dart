import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../core/text_utils.dart' show sanitizeFileName;

/// Writes [png] as `<name>.png` in [dir], which is ours alone: what an earlier share left there is deleted first.
Future<File> writeSharePng(Directory dir, String name, Uint8List png) async {
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  return File(p.join(dir.path, '${sanitizeFileName(name)}.png')).writeAsBytes(png);
}
