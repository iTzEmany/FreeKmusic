import '../l10n/app_localizations.dart';

enum SendStatus { sent, nothingToSend, unreachable }

/// Result of [ShareHubNotifier.sendOffer]: [sent] tracks travelled out of [total]; the rest were dropped by reason.
class SendOutcome {
  const SendOutcome(this.status, {required this.total, this.sent = 0, this.missing = 0, this.unsupported = 0, this.shadow = 0});
  const SendOutcome.unreachable(int total) : this(SendStatus.unreachable, total: total);

  final SendStatus status;
  final int total, sent, missing, unsupported, shadow;

  /// Everything went (no dropped track).
  bool get complete => status == SendStatus.sent && sent == total;

  /// The ready-to-show message for a sheet or tab; a single shared drop reason is named.
  String message(AppLocalizations l, String peerName) {
    switch (status) {
      case SendStatus.unreachable:
        return l.shareErrUnreachable;
      case SendStatus.nothingToSend:
        return l.offerNothingToSend;
      case SendStatus.sent:
        if (complete) return l.offerSent(peerName);
        final n = total - sent;
        // One shared reason names it; mixed reasons say only how many could not go.
        if (n == missing) return l.offerPartialMissing(sent, total, peerName, n);
        if (n == unsupported) return l.offerPartialUnsupported(sent, total, peerName, n);
        if (n == shadow) return l.offerPartialShadow(sent, total, peerName, n);
        return l.offerPartialMixed(sent, total, peerName, n);
    }
  }
}
