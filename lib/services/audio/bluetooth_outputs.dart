import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/app_log.dart';

const _channel = MethodChannel('codecore/audio');

/// A connected Bluetooth (A2DP) output, as the Android side reports it.
class BluetoothOutput {
  const BluetoothOutput({
    required this.name,
    required this.address,
    this.deviceClass,
  });
  final String name;
  final String address;
  final int? deviceClass;
}

class BluetoothSnapshot {
  const BluetoothSnapshot({
    this.permission = false,
    this.outputs = const [],
    this.ok = true,
  });
  final bool permission;
  final List<BluetoothOutput> outputs;

  /// False when the read itself failed (timeout, error): the list says nothing.
  final bool ok;

  static const empty = BluetoothSnapshot();

  /// Tolerant: missing fields or wrong types give the empty value.
  factory BluetoothSnapshot.parse(Object? raw) {
    if (raw is! Map) return empty;
    final outputs = <BluetoothOutput>[];
    final list = raw['outputs'];
    if (list is List) {
      for (final o in list) {
        if (o is! Map) continue;
        final address = o['address'];
        if (address is! String) continue;
        final name = o['name'];
        final cls = o['deviceClass'];
        outputs.add(
          BluetoothOutput(
            name: name is String ? name : address,
            address: address,
            deviceClass: cls is int ? cls : null,
          ),
        );
      }
    }
    return BluetoothSnapshot(
      permission: raw['permission'] == true,
      outputs: outputs,
      ok: raw['ok'] != false,
    );
  }
}

bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

final _changed = StreamController<void>.broadcast();
final _seen = StreamController<void>.broadcast();
final _connected = StreamController<BluetoothOutput>.broadcast();

/// A Bluetooth A2DP connection changed (the list may be different now).
Stream<void> get bluetoothChanged => _changed.stream;

/// A Bluetooth output showed up (needs no permission).
Stream<void> get bluetoothOutputSeen => _seen.stream;

/// A Bluetooth A2DP device just connected (`bluetoothConnected {address, name}`).
Stream<BluetoothOutput> get bluetoothConnected => _connected.stream;

/// Called by the single `codecore/audio` handler (see output_route.dart).
/// Returns true when the call was a Bluetooth event.
bool handleBluetoothCall(String method, [Object? args]) {
  switch (method) {
    case 'bluetoothChanged':
      _changed.add(null);
      return true;
    case 'bluetoothOutputSeen':
      _seen.add(null);
      return true;
    case 'bluetoothConnected':
      final o = BluetoothSnapshot.parse({
        'outputs': [args],
      }).outputs;
      if (o.isNotEmpty) _connected.add(o.first);
      return true;
  }
  return false;
}

Future<BluetoothSnapshot> fetchBluetoothOutputs() =>
    _fetch('bluetoothOutputs');

/// Paired audio devices, connected or not (the chooser of «Riprendi»).
Future<BluetoothSnapshot> fetchBondedBluetooth() => _fetch('bluetoothBonded');

Future<BluetoothSnapshot> _fetch(String method) async {
  if (!_android) return BluetoothSnapshot.empty;
  try {
    return BluetoothSnapshot.parse(await _channel.invokeMethod<Object>(method));
  } catch (e, st) {
    AppLog.w('$method unavailable', e, st);
    return const BluetoothSnapshot(ok: false);
  }
}

Future<bool> requestBluetoothPermission() =>
    _bool('requestBluetoothPermission');

Future<bool> bluetoothPermission() => _bool('bluetoothPermission');

/// A Bluetooth A2DP output is active now (needs no permission).
Future<bool> bluetoothOutputActive() => _bool('bluetoothOutputActive');

Future<bool> _bool(String method) async {
  if (!_android) return false;
  try {
    return await _channel.invokeMethod<bool>(method) ?? false;
  } catch (e, st) {
    AppLog.w('bluetooth $method failed', e, st);
    return false;
  }
}

/// Tells the native side which devices to watch for while the app is closed
/// (it enables the manifest receiver only when the list is not empty, R121).
Future<void> setResumeDevices(List<String> addresses) async {
  if (!_android) return;
  try {
    await _channel.invokeMethod<void>('setResumeDevices', addresses);
  } catch (e, st) {
    AppLog.w('resume devices not saved natively', e, st);
  }
}

/// While true (a Jam runs) the closed-app paths neither start the queue nor notify.
Future<void> setResumeBlocked(bool blocked) async {
  if (!_android) return;
  try {
    await _channel.invokeMethod<void>('setResumeBlocked', blocked);
  } catch (e, st) {
    AppLog.w('resume block not saved natively', e, st);
  }
}

/// Removes the «Riprendi» notification once playback runs or its tap is consumed.
Future<void> cancelResumeNotification() async {
  if (!_android) return;
  try {
    await _channel.invokeMethod<void>('cancelResumeNotification');
  } catch (e, st) {
    AppLog.w('resume notification not cancelled', e, st);
  }
}

/// CompanionDeviceManager presence needs Android 12 (API 31) or later.
Future<bool> companionSupported() => _bool('companionSupported');

/// Addresses with a system association (never throws: an empty list on failure).
Future<Set<String>> companionAssociations() async {
  if (!_android) return {};
  try {
    final l = await _channel.invokeMethod<List<Object?>>(
      'companionAssociations',
    );
    return {...?l?.whereType<String>()};
  } catch (e, st) {
    AppLog.w('companion associations unreadable', e, st);
    return {};
  }
}

/// Asks the system to associate [address] (its own dialog); true when it did.
Future<bool> companionAssociate(String address) =>
    _address('companionAssociate', address);

Future<bool> companionDisassociate(String address) =>
    _address('companionDisassociate', address);

Future<bool> _address(String method, String address) async {
  if (!_android) return false;
  try {
    return await _channel.invokeMethod<bool>(method, address) ?? false;
  } catch (e, st) {
    AppLog.w('bluetooth $method failed', e, st);
    return false;
  }
}
