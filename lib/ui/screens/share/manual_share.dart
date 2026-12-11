import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/share_providers.dart';
import '../../../services/share/lan_server.dart';
import '../../theme/tokens.dart';
import 'share_choice.dart';

/// State of the PIN server, owned by the screen: the card is a lazy list item and must not stop the server when scrolled away.
class ManualShareModel extends ChangeNotifier {
  ManualShareModel(this._controller);

  final ShareController _controller;
  ShareInfo? info;
  bool starting = false;
  bool noNetwork = false;
  bool _disposed = false;

  Future<void> start(List<int>? ids) async {
    starting = true;
    noNetwork = false;
    notifyListeners();
    final i = await _controller.startSharing(ids);
    if (_disposed) {
      await _controller.stopSharing();
      return;
    }
    starting = false;
    info = i;
    noNetwork = i == null;
    notifyListeners();
  }

  Future<void> stop() async {
    await _controller.stopSharing();
    if (_disposed) return;
    info = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.stopSharing();
    super.dispose();
  }
}

/// «Fatti collegare»: serves the library (or [initialTrackIds]) behind a PIN, for a device that cannot find this one.
class ManualShare extends ConsumerWidget {
  const ManualShare({super.key, required this.model, this.initialTrackIds});

  final ManualShareModel model;

  /// Null = ask «Tutta la libreria / Scegli brani» (D-909).
  final List<int>? initialTrackIds;

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final ids = initialTrackIds ?? await askTracksToShare(context, ref);
    if (ids != null) await model.start(ids);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.shareMineTitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: CcDims.gap8),
          if (model.info != null)
            _Active(info: model.info!, onStop: model.stop)
          else ...[
            Text(l.shareHint),
            const SizedBox(height: CcDims.gap12),
            FilledButton.icon(
              onPressed: model.starting ? null : () => _start(context, ref),
              icon: const Icon(Icons.wifi_tethering),
              label: Text(l.shareStart),
            ),
            if (model.noNetwork)
              Padding(
                padding: const EdgeInsets.only(top: CcDims.gap12),
                child: Text(
                  l.shareNoNetwork,
                  style: TextStyle(color: context.cc.error),
                ),
              ),
          ],
        ],
      ),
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
        const SizedBox(height: CcDims.gap12),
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
