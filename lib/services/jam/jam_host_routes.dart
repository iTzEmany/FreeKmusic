part of 'jam_host.dart';

/// HTTP routes of a Jam device, one handler per route (205.3).
extension JamHostRoutes on JamHost {
  Router buildRouter({String Function(Request)? clientIp}) {
    final router = Router();
    router.post('/request', (Request r) => _routeRequest(r, clientIp));
    router.get('/request/<id>', _routeRequestStatus);
    router.post('/request/<id>/cancel', _routeRequestCancel);
    router.get('/<sid>/state', _routeState);
    router.post('/<sid>/cmd', _routeCmd);
    router.get('/<sid>/time', _routeTime);
    router.post('/<sid>/invite', _routeInvite);
    router.post('/<sid>/leave', _routeLeave);
    router.get('/<sid>/file/<n>', _routeFile);
    router.get('/<sid>/meta/<n>', _routeMeta);
    router.get('/<sid>/cover/<n>', _routeCover);
    return router;
  }

  // Any Jam device: someone asks to join. A host adds them itself; a guest
  // forwards the invitation to the host once the user accepts.
  Future<Response> _routeRequest(Request r, String Function(Request)? clientIp) async {
    final ip = _ip(r, clientIp);
    if (!isLocalNetworkAddress(ip, allowLoopback: allowLoopback)) {
      return Response.forbidden('local network only');
    }
    expire();
    final times = _recent.putIfAbsent(ip, () => []);
    final cutoff = _now().subtract(const Duration(minutes: 1));
    times.removeWhere((t) => t.isBefore(cutoff));
    if (times.length >= maxRequestsPerMinute) {
      return Response(429, body: 'too many requests');
    }
    Object? body;
    try {
      body = jsonDecode(await r.readAsString());
    } on FormatException {
      return Response(400, body: 'bad json');
    }
    if (body is! Map) return Response(400, body: 'bad request');
    final id = body['fromId'], name = body['fromName'];
    final port = body['port'], token = body['token'];
    if (id is! String || name is! String || port is! int || token is! String) {
      return Response(400, body: 'bad request');
    }
    final res = admitRequest(id: id, name: name, port: port, token: token, ip: ip);
    if (res.status == JamAdmitStatus.accepted) times.add(_now());
    return switch (res.status) {
      JamAdmitStatus.accepted => JamHost._json({'requestId': res.request!.id}, 202),
      JamAdmitStatus.full => Response(409, body: 'full'),
      JamAdmitStatus.busy => Response(409, body: 'busy'),
      JamAdmitStatus.tooMany => Response(429, body: 'too many requests'),
      JamAdmitStatus.bad => Response(400, body: 'bad request'),
    };
  }

  // The requester polls the answer (token = its own request token).
  Response _routeRequestStatus(Request r, String id) {
    expire();
    final q = requests[id];
    if (q == null || !JamHost._tokenOk(q.token, r.headers['x-token'])) {
      return Response(401, body: 'unauthorized');
    }
    return JamHost._json({
      'status': q.status.name,
      'hostId': deviceId,
      'hostName': deviceName,
      if (q.status == JamRequestStatus.accepted) ...{
        'sessionId': q.sessionId,
        'token': q.sessionToken,
        'fileToken': q.fileToken,
        if (q.base != null) 'base': q.base,
      },
    });
  }

  // The requester withdraws.
  Response _routeRequestCancel(Request r, String id) {
    final q = requests[id];
    if (q == null || !JamHost._tokenOk(q.token, r.headers['x-token'])) {
      return Response(401, body: 'unauthorized');
    }
    if (q.status == JamRequestStatus.pending) {
      q.status = JamRequestStatus.cancelled;
      _notify();
    }
    return Response.ok('ok');
  }

  // Host: state, long polling on `since`.
  Future<Response> _routeState(Request r, String sid) async {
    if (_memberFor(r, sid) == null) {
      return Response(401, body: 'unauthorized');
    }
    final since = int.tryParse(r.url.queryParameters['since'] ?? '') ?? -1;
    var s = _state;
    if (s == null) return Response.notFound('no session');
    if (s.version <= since && !s.ended) {
      try {
        await _changes.stream.first.timeout(pollWait);
      } on TimeoutException {
        // fall through: the client just polls again
      }
      s = _state ?? s;
    }
    return JamHost._json(s.toJson());
  }

  // Host: commands from a guest.
  Future<Response> _routeCmd(Request r, String sid) async {
    final m = _memberFor(r, sid);
    if (m == null) return Response(401, body: 'unauthorized');
    Object? body;
    try {
      body = jsonDecode(await r.readAsString());
    } on FormatException {
      return Response(400, body: 'bad json');
    }
    final cmd = JamCommand.tryParse(body);
    if (cmd == null) return Response(400, body: 'bad command');
    final res = apply(cmd, from: m.id);
    if (!res.isOk) return JamHost._fail(res.error!);
    return JamHost._json(res.state!.toJson());
  }

  // Any participant: the host's clock, for synchronised playback.
  Response _routeTime(Request r, String sid) {
    if (_memberFor(r, sid) == null) {
      return Response(401, body: 'unauthorized');
    }
    return JamHost._json({'t': _now().millisecondsSinceEpoch});
  }

  // Host: a guest forwards an invitation accepted on its screen.
  Future<Response> _routeInvite(Request r, String sid) async {
    if (_memberFor(r, sid) == null) {
      return Response(401, body: 'unauthorized');
    }
    Object? body;
    try {
      body = jsonDecode(await r.readAsString());
    } on FormatException {
      return Response(400, body: 'bad json');
    }
    if (body is! Map) return Response(400, body: 'bad request');
    final id = body['id'], name = body['name'];
    final host = body['host'], port = body['port'];
    if (id is! String ||
        id.isEmpty ||
        id.length > 64 ||
        name is! String ||
        host is! String ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        !isLocalNetworkAddress(host, allowLoopback: allowLoopback)) {
      return Response(400, body: 'bad request');
    }
    // A muted device cannot get in through a guest either.
    if (gate?.isMuted(id) ?? false) return Response(409, body: 'blocked');
    final c = addMember(
        id: id,
        name: name.length > 60 ? name.substring(0, 60) : name,
        host: host,
        port: port);
    if (c == null) return Response(409, body: 'full');
    return JamHost._json({'token': c.token, 'fileToken': c.fileToken});
  }

  // Host: a guest leaves (only that guest and its items go away).
  Response _routeLeave(Request r, String sid) {
    final m = _memberFor(r, sid);
    if (m == null) return Response(401, body: 'unauthorized');
    removeMember(m.id);
    return Response.ok('ok');
  }

  // Owner: stream a queued item that this device owns.
  Future<Response> _routeFile(Request r, String sid, String n) async {
    final (:err, :item) = _ownedItem(r, sid, n);
    if (item == null) return err!;
    final path = await resolveFile?.call(item);
    if (path == null) return Response.notFound('not found');
    final file = File(path);
    if (!await file.exists()) return Response.notFound('not found');
    return rangedFileResponse(r, file);
  }

  // Owner: the TrackMeta of a queued item that this device owns.
  Future<Response> _routeMeta(Request r, String sid, String n) async {
    final (:err, :item) = _ownedItem(r, sid, n);
    if (item == null) return err!;
    final meta = await resolveMeta?.call(item);
    return meta == null ? Response.notFound('not found') : JamHost._json(meta.toJson());
  }

  // Owner: the cover image of a queued item that this device owns.
  Future<Response> _routeCover(Request r, String sid, String n) async {
    final (:err, :item) = _ownedItem(r, sid, n);
    if (item == null) return err!;
    final path = await resolveCover?.call(item);
    final file = path == null ? null : File(path);
    if (file == null || !await file.exists()) return Response.notFound('not found');
    return Response.ok(file.openRead(), headers: {
      'content-type': path!.endsWith('.png') ? 'image/png' : 'image/jpeg',
      'content-length': '${await file.length()}',
    });
  }
}
