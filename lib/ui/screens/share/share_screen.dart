import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../providers/share_providers.dart' show shareControllerProvider;
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import 'manual_share.dart';
import 'receive_tab.dart';

/// «Collegamento manuale» (D-879): IP and PIN for devices that do not find each other, and «Ricevi dalla rete locale».
/// Everything else done with another device (send, continue, Jam, sync) is in the Devices sheet (D-864).
class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key, this.initialTrackIds, this.openDevices});

  /// Tracks the PIN server serves; null = the whole library.
  final List<int>? initialTrackIds;

  /// Opens the Devices sheet; null when this screen was reached from it.
  final VoidCallback? openDevices;

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  late final ShareHubNotifier _hub;
  late final ManualShareModel _manual;

  /// Keeps the connection and its list when the window goes from one column to two.
  final _receive = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Captured now: `ref` must not be used from dispose().
    _hub = ref.read(shareHubProvider.notifier);
    _hub.enter();
    _manual = ManualShareModel(ref.read(shareControllerProvider));
  }

  @override
  void dispose() {
    // Leaving does not stop open outgoing offers: the hub keeps serving them.
    _hub.leave();
    _manual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final top = <Widget>[
      if (Platform.isWindows)
        Container(
          margin: const EdgeInsets.only(bottom: CcDims.gap12),
          padding: const EdgeInsets.all(CcDims.gap12),
          decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: cc.accentSoft),
              const SizedBox(width: CcDims.gap12),
              Expanded(child: Text(l.shareFirewall)),
            ],
          ),
        ),
      Text(l.shareManualIntro, style: Theme.of(context).textTheme.titleMedium),
      if (widget.openDevices != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: widget.openDevices, child: Text(l.shareOpenDevices)),
        ),
      const SizedBox(height: CcDims.gap12),
    ];
    final give = <Widget>[
      ManualShare(model: _manual, initialTrackIds: widget.initialTrackIds),
      Consumer(
        builder: (context, ref, _) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.receiveFromLan),
          subtitle: Text(l.receiveFromLanHint),
          value: ref.watch(settingsProvider.select((s) => s.receiveFromLan)),
          // The hub reacts to this setting (service, notification, discovery).
          onChanged: (v) => ref.read(settingsProvider.notifier).update((s) => s.copyWith(receiveFromLan: v)),
        ),
      ),
    ];
    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: l.shareTitle),
      body: PageFrame.list(
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < CcDims.wideBreakpoint) {
              return ReceiveTab(key: _receive, header: top, footer: give);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: top),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ReceiveTab(key: _receive)),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(CcDims.margin).withDock(context),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: give),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
