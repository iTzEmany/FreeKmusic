import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../core/platform.dart';
import '../services/jam/remote/jam_beacon.dart';
import '../services/jam/remote/jam_invite.dart';
import '../services/jam/remote/jam_protocol.dart';
import 'jam_gate_providers.dart';
import 'jam_providers.dart';
import 'jam_broker_providers.dart' show jamCryptoProvider;
import 'settings_providers.dart';
import 'settings_save.dart';
import 'share_hub.dart';

/// The Bluetooth beacon; inert off Android (nothing is supported there, R-146).
final jamBeaconProvider = Provider<JamBeacon>((_) {
  if (isAndroid) return ChannelJamBeacon();
  return FakeJamBeacon()
    ..caps = const JamBeaconCapabilities()
    ..perms = const JamBeaconPermissions();
});

/// Whether the platform has the Bluetooth beacon at all (settings hide its switch otherwise).
final jamBleAvailableProvider = Provider<bool>((_) => isAndroid);

/// Time source of the nearby list; tests replace it.
final jamNearbyNowProvider = Provider<DateTime Function()>((_) => DateTime.now);


/// «Cerca Jam vicine»: off after a refused permission, back on from the settings (R-138).
class JamNearbyScanNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(settingsStoreProvider).readJamNearbyScan();

  void set(bool v) {
    state = v;
    fireAndLog(persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeJamNearbyScan(v), 'jamNearbyScan'), 'save jamNearbyScan');
  }
}

final jamNearbyScanProvider = NotifierProvider<JamNearbyScanNotifier, bool>(JamNearbyScanNotifier.new);

/// A Jam heard over Bluetooth. [friendName] is set when a saved friend hosts it.
class JamNearbyJam {
  const JamNearbyJam({
    required this.key,
    required this.advert,
    required this.rssi,
    required this.seen,
    this.friendName,
    this.dismissed = false,
  });

  /// base64url of the Jam id: the same Jam keeps the same key across packets.
  final String key;
  final JamAdvert advert;
  final int rssi;
  final DateTime seen;
  final String? friendName;
  final bool dismissed;

  JamNearbyJam copyWith({JamAdvert? advert, int? rssi, DateTime? seen, String? friendName, bool? dismissed}) =>
      JamNearbyJam(
        key: key,
        advert: advert ?? this.advert,
        rssi: rssi ?? this.rssi,
        seen: seen ?? this.seen,
        friendName: friendName ?? this.friendName,
        dismissed: dismissed ?? this.dismissed,
      );

  /// The host accepts a token for its window and the next one: an entry heard in
  /// window w is worth asking with until the end of w+1 (R-137).
  bool validAt(DateTime now) =>
      now.millisecondsSinceEpoch < (JamProtocol.windowOf(seen.millisecondsSinceEpoch) + 2) * JamWire.windowMs;

  /// What to ask with: the newest token seen (R-137).
  JamInvite get invite => JamInvite.fromAdvert(advert);
}

/// Jams announced nearby, friends first. Scans only in the foreground, with no
/// Jam going, with the permission and the setting on; otherwise it is empty and
/// holds no timer and no scan (RNF-16).
class JamNearbyNotifier extends Notifier<List<JamNearbyJam>> {
  late JamBeacon _beacon;
  bool _foreground = true;
  bool _busy = false, _again = false;
  bool _scanning = false;
  JamProtocol? _protocol;
  StreamSubscription<JamBeaconFound>? _sub;
  Timer? _prune;
  final _dismissed = <String>{};

  @override
  List<JamNearbyJam> build() {
    _beacon = ref.watch(jamBeaconProvider);
    final s = WidgetsBinding.instance.lifecycleState;
    _foreground = _isForeground(s);
    final life = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = _isForeground(s);
        refresh();
      },
    );
    // The native scan died (error, Bluetooth off): not active any more, retried at the next refresh.
    final failSub = _beacon.failed.listen((k) {
      if (k != JamBeaconKind.scan || !_scanning) return;
      AppLog.w('jam nearby: the scan was lost');
      unawaited(_stop(stopNative: false));
    });
    ref.listen(jamNearbyScanProvider, (_, _) => refresh());
    ref.listen(jamProvider.select(_busyWith), (_, _) => refresh());
    ref.onDispose(() {
      life.dispose();
      unawaited(failSub.cancel());
      unawaited(_stop(clear: false));
    });
    scheduleMicrotask(refresh);
    return const [];
  }

  // `inactive` (a dialog, the permission prompt) is still in front of the user.
  static bool _isForeground(AppLifecycleState? s) =>
      s == null || (s != AppLifecycleState.paused && s != AppLifecycleState.hidden && s != AppLifecycleState.detached);

  /// Re-evaluates the conditions; also after a permission answer.
  void refresh() {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    unawaited(_sync());
  }

  Future<void> _sync() async {
    try {
      do {
        _again = false;
        final want = await _wanted();
        if (!ref.mounted) return;
        if (want && !_scanning) {
          await _start();
        } else if (!want && _scanning) {
          await _stop();
        }
      } while (_again && ref.mounted);
    } on Object catch (e, st) {
      AppLog.w('jam nearby: could not sync', e, st);
    } finally {
      _busy = false;
    }
  }

  /// A Jam going on (or being asked for) stops the search; one that ended, seen or not, does not.
  static bool _busyWith(JamUiState j) => (j.phase != JamPhase.idle && j.phase != JamPhase.ended) || j.inviting;

  Future<bool> _wanted() async {
    if (!_foreground || !ref.read(jamNearbyScanProvider)) return false;
    final j = ref.read(jamProvider);
    if (_busyWith(j)) return false;
    final caps = await _beacon.capabilities();
    if (!caps.scan || !caps.bluetoothOn || caps.locationOff) return false;
    return (await _beacon.permissions()).scan;
  }

  Future<void> _start() async {
    _protocol ??= JamProtocol(await ref.read(jamCryptoProvider.future));
    await ref.read(jamFriendsProvider).ready;
    if (!ref.mounted) return;
    _sub = _beacon.found.listen(_onFound);
    final started = await _beacon.startScan();
    if (!started || !ref.mounted) {
      await _sub?.cancel();
      _sub = null;
      if (started) await _beacon.stopScan(); // disposed while starting
      return;
    }
    _scanning = true;
    _prune = Timer.periodic(const Duration(seconds: 10), (_) => _expire());
  }

  Future<void> _stop({bool clear = true, bool stopNative = true}) async {
    final was = _scanning;
    _scanning = false;
    _prune?.cancel();
    _prune = null;
    unawaited(_sub?.cancel());
    _sub = null;
    if (was && stopNative) await _beacon.stopScan();
    if (clear && ref.mounted && state.isNotEmpty) state = const [];
  }

  void _onFound(JamBeaconFound f) {
    final p = _protocol;
    if (p == null || !ref.mounted) return;
    final adv = p.decodeAdvert(f.bytes);
    if (adv == null) return;
    final now = ref.read(jamNearbyNowProvider)();
    final key = b64u(adv.jamId);
    final friend = ref.read(jamFriendsProvider).match(p, adv.friendLabel, now.millisecondsSinceEpoch, adv.fingerprint);
    final old = state.where((e) => e.key == key).firstOrNull;
    // The friend is recomputed each time: a forgotten friend loses the name.
    final next = JamNearbyJam(
      key: key,
      advert: adv,
      rssi: f.rssi,
      seen: now,
      friendName: friend?.name,
      dismissed: old?.dismissed ?? _dismissed.contains(key),
    );
    final rest = state.where((e) => e.key != key);
    state = [...rest, next]..sort(_order);
  }

  static int _order(JamNearbyJam a, JamNearbyJam b) {
    if ((a.friendName != null) != (b.friendName != null)) return a.friendName != null ? -1 : 1;
    return b.rssi.compareTo(a.rssi);
  }

  /// Drops the entries whose token the host no longer accepts; also run at tap time.
  void expire() => _expire();

  void _expire() {
    final now = ref.read(jamNearbyNowProvider)();
    final live = [
      for (final e in state)
        if (e.validAt(now)) e,
    ];
    if (live.length == state.length) return;
    // A Jam that stopped announcing is forgotten, so its next one invites again.
    _dismissed.retainAll({for (final e in live) e.key});
    state = live;
  }

  /// Closes the banner for this Jam (the row in «Dispositivi» stays).
  void dismiss(String key) {
    _dismissed.add(key);
    state = [
      for (final e in state) e.key == key ? e.copyWith(dismissed: true) : e,
    ];
  }
}

final jamNearbyProvider = NotifierProvider<JamNearbyNotifier, List<JamNearbyJam>>(JamNearbyNotifier.new);

/// Nearby Jams not already shown as a LAN row: on the same network the LAN row
/// of the same Jam id wins (R-137).
final jamNearbyVisibleProvider = Provider<List<JamNearbyJam>>((ref) {
  final lan = {
    for (final p in ref.watch(shareHubProvider.select((h) => h.peers)))
      if (p.jamRid != null) p.jamRid,
  };
  return [
    for (final e in ref.watch(jamNearbyProvider))
      if (!lan.contains(e.key)) e,
  ];
});

/// The Jam of the banner: the first one not closed.
final jamNearbyBannerProvider = Provider<JamNearbyJam?>(
  (ref) => ref.watch(jamNearbyVisibleProvider).where((e) => !e.dismissed).firstOrNull,
);
