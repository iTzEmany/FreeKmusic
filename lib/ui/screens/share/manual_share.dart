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

/// One of the two tasks of the manual link: a titled block.
class ShareBlock extends StatelessWidget {
  const ShareBlock({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: CcDims.gap12),
    padding: const EdgeInsets.all(CcDims.gap16),
    decoration: BoxDecoration(color: context.cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        const SizedBox(height: CcDims.gap8),
        ...children,
      ],
    ),
  );
}

/// The wait inside a button.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: CcDims.gap18,
    child: CircularProgressIndicator(strokeWidth: CcDims.rBar),
  );
}

/// «Fatti prendere»: serves the library (or [initialTrackIds]) behind a PIN, for a device that cannot find this one.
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
      builder: (context, _) => ShareBlock(
        title: l.shareMineTitle,
        children: [
          if (model.info != null)
            _Active(info: model.info!, onStop: model.stop)
          else ...[
            Text(l.shareHint),
            const SizedBox(height: CcDims.gap12),
            FilledButton.tonalIcon(
              onPressed: model.starting ? null : () => _start(context, ref),
              icon: model.starting ? const ButtonSpinner() : const Icon(Icons.wifi_tethering),
              label: Text(l.shareStart),
            ),
            if (model.noNetwork)
              Padding(
                padding: const EdgeInsets.only(top: CcDims.gap12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(l.shareNoNetwork, style: TextStyle(color: context.cc.danger)),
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
        Semantics(
          liveRegion: true,
          child: Text(l.shareActive, style: Theme.of(context).textTheme.titleMedium),
        ),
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
