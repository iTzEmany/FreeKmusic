import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/repositories/enrich_parts.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/credits_providers.dart';
import '../../../providers/online_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/credits_section.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/skeleton.dart';

/// The manual «Aggiorna»: credits and curiosities again. False when it failed.
Future<bool> refreshCredits(WidgetRef ref, int trackId) async {
  try {
    final out = await ref.read(enrichEngineProvider).completeOne(trackId, {
      EnrichPart.credits,
      EnrichPart.curio, // the switch is for the automatic search only
    }, force: true);
    final o = out[EnrichPart.credits];
    return o != PartOutcome.failed && o != PartOutcome.limited;
  } on Object catch (e, st) {
    AppLog.w('credits refresh failed', e, st);
    return false;
  }
}

/// «Crediti» panel of the playing track: details and people, with loading,
/// empty and failed states. A failed refresh keeps the saved rows.
class CreditsPanel extends ConsumerStatefulWidget {
  const CreditsPanel({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<CreditsPanel> createState() => _CreditsPanelState();
}

class _CreditsPanelState extends ConsumerState<CreditsPanel> {
  bool _busy = false;
  bool _failed = false;

  @override
  void didUpdateWidget(CreditsPanel old) {
    super.didUpdateWidget(old);
    if (old.track.id != widget.track.id) _busy = _failed = false;
  }

  Future<void> _refresh() async {
    final id = widget.track.id;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await refreshCredits(ref, id);
    if (!mounted || id != widget.track.id) return;
    setState(() {
      _busy = false;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final id = widget.track.id;
    final canRefresh = ref.watch(settingsProvider.select((s) => s.creditsDetails));
    ref.listen(trackCreditsProvider(id), (_, next) {
      if (next.hasError && !next.isLoading) {
        AppLog.w('could not read the credits', next.error!, next.stackTrace);
      }
    });
    final async = ref.watch(trackCreditsProvider(id));
    final data = async.value;
    final has = data != null && CreditsSection.hasContent(data.credits, data.details);
    final people = data == null ? 0 : CreditsSection.peopleCount(data.credits);
    final readFailed = data == null && async.hasError;
    final loading = !readFailed && !has && (_busy || data == null);
    return PanelPage(
      title: l.enrichPartCredits,
      subtitle: people > 0 ? l.creditsPeopleCount(people) : null,
      actions: [
        if (canRefresh)
          PanelAction(
            icon: Icons.refresh_rounded,
            label: l.creditsRefresh,
            busy: _busy,
            onPressed: _refresh,
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        children: [
          if (readFailed || _failed)
            PanelState.error(
              title: l.creditsRefreshFailed,
              message: has ? l.creditsKeptHelp : null,
              retryLabel: l.retry,
              onRetry: readFailed ? () => ref.invalidate(trackCreditsProvider(id)) : _refresh,
            )
          else if (loading) ...[
            PanelState.loading(title: l.creditsLoading),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: Skeleton.card(lines: 4, roles: true, onCard: false),
            ),
          ] else if (!has)
            PanelState.empty(icon: Icons.groups_rounded, title: l.creditsEmpty),
          if (has)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: CreditsSection(data.credits, data.details, key: ValueKey(id), panel: true),
            ),
        ],
      ),
    );
  }
}
