import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/share_providers.dart';
import '../../../services/share/lan_server.dart';
import '../../theme/tokens.dart';

/// «Fatti collegare»: serves the library (or [initialTrackIds]) behind a PIN, for a device that cannot find this one.
/// The PIN server only lives while this widget does.
class ManualShare extends ConsumerStatefulWidget {
  const ManualShare({super.key, this.initialTrackIds});

  final List<int>? initialTrackIds;

  @override
  ConsumerState<ManualShare> createState() => _ManualShareState();
}

class _ManualShareState extends ConsumerState<ManualShare> {
  ShareInfo? _info;
  bool _starting = false;
  bool _noNetwork = false;
  late final ShareController _controller;

  @override
  void initState() {
    super.initState();
    // Captured now: `ref` must not be used from dispose().
    _controller = ref.read(shareControllerProvider);
  }

  @override
  void dispose() {
    _controller.stopSharing();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _starting = true;
      _noNetwork = false;
    });
    final info = await _controller.startSharing(widget.initialTrackIds);
    if (!mounted) return;
    setState(() {
      _starting = false;
      _info = info;
      _noNetwork = info == null;
    });
  }

  Future<void> _stop() async {
    await _controller.stopSharing();
    if (mounted) setState(() => _info = null);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.shareMineTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (_info != null)
          _Active(info: _info!, onStop: _stop)
        else ...[
          Text(l.shareHint),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _starting ? null : _start,
            icon: const Icon(Icons.wifi_tethering),
            label: Text(l.shareStart),
          ),
          if (_noNetwork)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap12),
              child: Text(l.shareNoNetwork, style: TextStyle(color: context.cc.error)),
            ),
        ],
      ],
    );
  }
}

class _Active extends StatelessWidget {
  const _Active({required this.info, required this.onStop});

  final ShareInfo info;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final url = 'http://${info.host}:${info.port}/?pin=${info.pin}';
    return Column(
      children: [
        Text(l.shareActive, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Container(
          // A QR needs a light quiet zone in every theme.
          color: Colors.white,
          padding: const EdgeInsets.all(CcDims.gap8),
          child: QrImageView(data: url, size: 180),
        ),
        ListTile(
          title: Text(l.shareAddress),
          subtitle: SelectableText(
            '${info.host}:${info.port}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        ListTile(
          title: Text(l.sharePin),
          subtitle: SelectableText(
            info.pin,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(letterSpacing: 4),
          ),
        ),
        FilledButton.icon(
          onPressed: onStop,
          icon: const Icon(Icons.stop),
          label: Text(l.shareStop),
        ),
      ],
    );
  }
}
