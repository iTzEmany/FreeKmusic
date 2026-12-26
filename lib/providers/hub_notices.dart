import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/scheduler.dart' show SchedulerBinding;

import '../l10n/app_localizations.dart';
import '../services/jam/jam_host.dart';
import '../services/notifications/desktop_notifier.dart';
import '../services/share/offers.dart';
import '../services/share/share_notifier.dart';

/// What the person is told about an offer (a dialog with the app in front) or a Jam request (the shell shows its
/// own list): a notification (app in the background, answered through [onAction]) or a notice on the computer.
/// All the waiting Jam requests share one notification: Accept/Decline for a single one, a count for more.
/// Port style: the owner passes functions, never the notifier.
class HubNotices {
  HubNotices({
    required this.platform,
    required this.l10n,
    required this.desktop,
    required this.jam,
    required this.service,
    required this.onJamAction,
    required this.openRequests,
    required this.acceptOffer,
    required this.declineOffer,
  });

  final ShareNotifier Function() platform;
  final AppLocalizations Function() l10n;
  final DesktopNotifier? Function() desktop;
  final JamHost? Function() jam;
  final OfferService? Function() service;

  /// Set by the Jam controller, read when an answer comes: the user answered a request from a notification.
  final FutureOr<void> Function(JamRequest request, bool accept)? Function() onJamAction;

  /// Opens the sheet with the waiting Jam requests.
  final void Function() openRequests;
  final void Function(IncomingOffer o) acceptOffer;
  final void Function(IncomingOffer o) declineOffer;

  final _incoming = StreamController<IncomingOffer>.broadcast();
  final _notified = <String>{}; // offers currently shown as notifications
  final _asked = <String>{}; // Jam requests the user has to answer (not the automatic ones)
  final _alerted = <String>{}; // requests a notification already rang for
  String? _jamShown; // what the Jam notification says: a request id, '#count', null if none
  JamHost? _watched;
  StreamSubscription<void>? _jamSub;

  /// New pending offers (the shell turns them into a dialog).
  Stream<IncomingOffer> get newIncoming => _incoming.stream;

  void onAction(String offerId, bool accept) {
    final req = jam()?.requests[offerId];
    if (req != null) {
      if (req.status == JamRequestStatus.pending) onJamAction()?.call(req, accept);
      _repostJam();
      return;
    }
    final o = service()?.incoming[offerId];
    if (o == null) return _repostJam(); // not an offer: the button of a request gone meanwhile
    if (o.status != OfferStatus.pending) return;
    _notified.remove(offerId);
    accept ? acceptOffer(o) : declineOffer(o);
  }

  /// After a button: Dart alone clears the Jam notification (the receiver does not) and posts what still waits.
  void _repostJam() {
    _jamShown = null;
    platform().clearJamRequests();
    _syncJam();
  }

  /// The app leaves the screen: what still waits becomes a notification.
  /// Synchronous, so that the clear of an immediate return always follows it.
  void onPause() => _syncJam();

  void onResume() {
    // Offers that arrived while in the background become a normal dialog.
    for (final id in _notified.toList()) {
      final o = service()?.incoming[id];
      platform().clearOffer(id);
      if (o != null && o.status == OfferStatus.pending) _incoming.add(o);
    }
    _notified.clear();
    // Always: a notification can outlive the process that posted it.
    _jamShown = null;
    platform().clearJamRequests();
    if (jam()?.pending.any((r) => r.status == JamRequestStatus.pending) ?? false) openRequests();
  }

  Future<void> surfaceIncoming(IncomingOffer o) async {
    final l = l10n();
    final title = o.trusted ? l.incomingTrustedTitle(o.fromName) : l.incomingTitle(o.fromName);
    final mb = (o.totalBytes / 1048576).toStringAsFixed(1);
    final body = o.items.isEmpty && o.streams.isNotEmpty
        ? l.incomingStreams(o.streams.length)
        : l.incomingBody(o.items.length, mb);
    // The computer (D-874): the dialog is queued below; a window not in front also gets a system notice.
    final notice = desktop();
    if (notice != null && SchedulerBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      notice.show(title: title, body: body).ignore(); // never throws
    }
    if (await platform().isForeground()) {
      _incoming.add(o);
      return;
    }
    _notified.add(o.offerId);
    platform().showOffer(
      offerId: o.offerId,
      title: title,
      body: body,
      accept: l.accept,
      decline: l.decline,
    );
  }

  Future<void> surfaceJamRequest(JamRequest r) async {
    _watch(jam());
    _asked.add(r.id);
    final notice = desktop();
    final count = _waiting().length;
    if (notice != null && count > 0 && SchedulerBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      final l = l10n();
      notice.show(title: _inJam ? l.jamNoticeDesktopTitle(count) : l.jamRequestsToStart(count), body: _jamTitle(l, r)).ignore(); // never throws
    }
    if (!await platform().isForeground()) _syncJam();
  }

  /// Follows the answers and expiries of [host] while a notification is up.
  void _watch(JamHost? host) {
    if (host == null || identical(host, _watched)) return;
    _watched = host;
    _jamSub?.cancel();
    _jamSub = host.changes.listen(
      (_) {
        if (_jamShown != null) _syncJam();
      },
      // The hub stopped: nobody can answer the buttons any more.
      onDone: () {
        if (_jamShown == null) return;
        _jamShown = null;
        platform().clearJamRequests();
      },
    );
  }

  List<JamRequest> _waiting() => [
        for (final r in jam()?.pending ?? const <JamRequest>[])
          if (r.status == JamRequestStatus.pending && _asked.contains(r.id)) r,
      ];

  bool get _inJam => (jam()?.hosting ?? false) || (jam()?.isGuest ?? false);

  String _jamTitle(AppLocalizations l, JamRequest r) =>
      _inJam ? l.jamNoticeJoinTitle(r.fromName) : l.jamIncomingTitle(r.fromName);

  void _syncJam() {
    final waiting = _waiting();
    final one = waiting.length == 1 ? waiting.single : null;
    final shown = waiting.isEmpty ? null : one?.id ?? '#${waiting.length}';
    if (shown == _jamShown) return;
    _jamShown = shown;
    if (shown == null) {
      platform().clearJamRequests();
      return;
    }
    final l = l10n();
    // A new request rings, a change of the count does not.
    final alert = waiting.any((r) => !_alerted.contains(r.id));
    _alerted.addAll(waiting.map((r) => r.id));
    platform().showJamRequests(
      alert: alert,
      requestId: one?.id,
      title: one != null
          ? _jamTitle(l, one)
          : _inJam
          ? l.jamNoticeSummary(waiting.length)
          : l.jamRequestsToStart(waiting.length),
      body: l.jamIncomingBody,
      accept: l.accept,
      decline: l.decline,
      open: l.jamNoticeOpen,
      // shortcut: only a backstop for a dead process, the expiry itself clears it.
      timeout: waiting.map((r) => r.ttl).reduce((a, b) => a > b ? a : b),
    );
  }

  void clearStale() {
    final s = service();
    if (s == null) return;
    for (final id in _notified.toList()) {
      final o = s.incoming[id];
      if (o == null || o.status != OfferStatus.pending) {
        _notified.remove(id);
        platform().clearOffer(id);
      }
    }
  }
}
