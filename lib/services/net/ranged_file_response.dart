import 'dart:io';

import 'package:shelf/shelf.dart';

/// Parsed `Range` header. [RangeResult.invalid] marks a 416, [isFull] no range.
class RangeResult {
  const RangeResult(this.start, this.end, {this.isFull = false});

  static const invalid = RangeResult(-1, -1);
  static const full = RangeResult(0, 0, isFull: true);

  final int start, end;
  final bool isFull;
}

/// `bytes=a-b`, `bytes=a-` and the suffix `bytes=-n` over a file of [size] bytes (one range only).
RangeResult parseRange(String? header, int size) {
  if (header == null || header.isEmpty) return RangeResult.full;
  final m = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(header.trim());
  if (m == null || size <= 0) return RangeResult.invalid;
  final a = m.group(1)!, b = m.group(2)!;
  if (a.isEmpty && b.isEmpty) return RangeResult.invalid;
  int start, end;
  // A number too long for an int is not a range (416), never a crash.
  final pa = int.tryParse(a), pb = int.tryParse(b);
  if ((a.isNotEmpty && pa == null) || (b.isNotEmpty && pb == null)) return RangeResult.invalid;
  if (a.isEmpty) {
    final n = pb!; // suffix: last n bytes
    if (n == 0) return RangeResult.invalid;
    start = n >= size ? 0 : size - n;
    end = size - 1;
  } else {
    start = pa!;
    end = b.isEmpty ? size - 1 : pb!;
    if (end >= size) end = size - 1;
  }
  if (start > end || start >= size) return RangeResult.invalid;
  return RangeResult(start, end);
}

/// Serves [file] (the caller has checked it exists) honouring the request's `Range`: 200 with no range, 206 with
/// a satisfiable one, 416 (`content-range: bytes */size`) otherwise. Headers: `content-type` (octet-stream by
/// default), `accept-ranges`, `content-length`, and `content-range` on a 206.
///
/// The size is read once, before the body opens. If the file changes size afterwards the body is just what
/// `openRead` yields while `content-length` keeps the old figure (the connection then ends short or is cut by
/// shelf): the receiver sees a failed transfer and retries, never a wrong-but-complete file.
///
/// [onServe] runs once the range is known to be satisfiable, before the body is built. [wrap] decorates the body
/// stream; [from] is the offset of its first byte.
Future<Response> rangedFileResponse(
  Request request,
  File file, {
  String contentType = 'application/octet-stream',
  void Function()? onServe,
  Stream<List<int>> Function(int from, Stream<List<int>> body)? wrap,
}) async {
  final size = await file.length();
  final range = parseRange(request.headers['range'], size);
  if (identical(range, RangeResult.invalid)) {
    return Response(416, headers: {'content-range': 'bytes */$size'});
  }
  onServe?.call();
  final base = {'content-type': contentType, 'accept-ranges': 'bytes'};
  if (range.isFull) {
    final body = file.openRead();
    return Response.ok(wrap?.call(0, body) ?? body, headers: {...base, 'content-length': '$size'});
  }
  final body = file.openRead(range.start, range.end + 1);
  return Response(206, body: wrap?.call(range.start, body) ?? body, headers: {
    ...base,
    'content-length': '${range.end - range.start + 1}',
    'content-range': 'bytes ${range.start}-${range.end}/$size',
  });
}
