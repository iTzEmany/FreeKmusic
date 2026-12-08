import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/scheduler.dart' show SchedulerBinding;

import '../l10n/app_localizations.dart';
import '../services/jam/jam_host.dart';
import '../services/notifications/desktop_notifier.dart';
import '../services/share/offers.dart';
import '../services/share/share_notifier.dart';

/// What the person is told about an offer or a Jam request: a dialog (new request, app in front), a notification
/// (app in the background, answered through [onAction]) or a notice on the computer. Port style: the owner passes
/// functions, never the notifier.
class HubNotices {
  HubNotices({
    required this.platform,
    required this.l10n,
    required this.desktop,
    required this.jam,
    required this.service,
    required this.onJamAction,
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
  final void Function(IncomingOffer o) acceptOffer;
  final void Function(IncomingOffer o) declineOffer;

  final _incoming = StreamController<IncomingOffer>.broadcast();
  final _jamRequests = StreamController<JamRequest>.broadcast();
  final _notified = <String>{}; // offers currently shown as notifications

  /// New pending offers (the shell turns them into a dialog).
  Stream<IncomingOffer> get newIncoming => _incoming.stream;

  /// New Jam requests (dialog in the foreground, notification otherwise).
  Stream<JamRequest> get newJamRequests => _jamRequests.stream;

  void onAction(String offerId, bool accept) {
    final req = jam()?.requests[offerId];
    if (req != null) {
      _notified.remove(offerId);
      onJamAction()?.call(req, accept);
      return;
    }
    final o = service()?.incoming[offerId];
    if (o == null || o.status != OfferStatus.pending) return;
    _notified.remove(offerId);
    accept ? acceptOffer(o) : declineOffer(o);
  }

  void onResume() {
    // Offers that arrived while in the background become a normal dialog.
    for (final id in _notified.toList()) {
      final o = service()?.incoming[id];
      platform().clearOffer(id);
      if (o != null && o.status == OfferStatus.pending) _incoming.add(o);
      final r = jam()?.requests[id];
      if (r != null && r.status == JamRequestStatus.pending) {
        _jamRequests.add(r);
      }
    }
    _notified.clear();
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
    if (await platform().isForeground()) {
      _jamRequests.add(r);
      return;
    }
    final l = l10n();
    _notified.add(r.id);
    platform().showOffer(
      offerId: r.id,
      title: l.jamIncomingTitle(r.fromName),
      body: l.jamIncomingBody,
      accept: l.accept,
      decline: l.decline,
    );
  }

  void clearStale() {
    final s = service();
    if (s == null) return;
    for (final id in _notified.toList()) {
      final r = jam()?.requests[id];
      if (r != null) {
        if (r.status != JamRequestStatus.pending) {
          _notified.remove(id);
          platform().clearOffer(id);
        }
        continue;
      }
      final o = s.incoming[id];
      if (o == null || o.status != OfferStatus.pending) {
        _notified.remove(id);
        platform().clearOffer(id);
      }
    }
  }
}
