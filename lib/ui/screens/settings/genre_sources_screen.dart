import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/discogs_providers.dart';
import '../../../providers/issue_providers.dart' show linkOpenerProvider;
import '../../../providers/online_providers.dart' show discogsKeyProvider;
import '../../../services/online/catalog/discogs_client.dart' show DiscogsCheck;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/show_msg.dart';
import 'genre_recheck_section.dart';

const discogsDevelopersUrl = 'https://www.discogs.com/settings/developers';

/// The settings row that opens «Fonti dei generi».
class GenreSourcesTile extends ConsumerWidget {
  const GenreSourcesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final key = ref.watch(discogsKeyStateProvider).value;
    return ListTile(
      title: Text(l.genreSourcesTitle),
      subtitle: Text(
        key == null
            ? l.discogsRowOff
            : key.refused
            ? l.discogsKeyRefused
            : l.discogsRowOn,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => ShellNav.open<void>(context, const GenreSourcesScreen()),
    );
  }
}

/// The optional Discogs key: missing, works or refused. The stored key is never shown but for its last four.
class GenreSourcesScreen extends ConsumerStatefulWidget {
  const GenreSourcesScreen({super.key});

  @override
  ConsumerState<GenreSourcesScreen> createState() => _GenreSourcesScreenState();
}

class _GenreSourcesScreenState extends ConsumerState<GenreSourcesScreen> {
  final _field = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() => _busy = true);
    try {
      final result = await ref.read(discogsKeyOpsProvider).test(_field.text);
      if (!mounted) return;
      if (result == DiscogsCheck.unreachable) showMsg(context, context.l10n.discogsKeyUnreachable);
      if (result == DiscogsCheck.refused) {
        // A refused typed key is not stored: say so here, and that a good old one stays. A refused stored
        // one already says it under the field.
        final stored = await ref.read(discogsKeyProvider).read();
        if (!mounted) return;
        final l = context.l10n;
        if (stored?.refused != true) {
          showMsg(context, stored == null ? l.discogsKeyRefused : '${l.discogsKeyRefused} ${l.discogsKeyKept}');
        }
      }
      if (result == DiscogsCheck.works || result == DiscogsCheck.refused) _field.clear();
    } on Object catch (e, st) {
      // The type only: nothing that could carry the key.
      AppLog.w('discogs key not tested (${e.runtimeType})', null, st);
      if (mounted) showMsg(context, context.l10n.discogsKeyUnreachable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final failed = context.l10n.discogsOpenFailed;
    if (await ref.read(linkOpenerProvider).open(discogsDevelopersUrl)) return;
    if (mounted) showMsg(context, failed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final key = ref.watch(discogsKeyStateProvider).value;
    final theme = Theme.of(context).textTheme;
    final works = key != null && !key.refused;
    final last = key == null ? '' : key.token.substring(key.token.length < 4 ? 0 : key.token.length - 4);
    return Scaffold(
      appBar: CcAppBar(contentWidth: 640, compactTitle: true, title: l.genreSourcesTitle),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(CcDims.gap16),
            children: [
              Text(l.discogsKeyTitle, style: theme.titleMedium),
              const SizedBox(height: CcDims.gap8),
              Text(l.discogsKeyWhat),
              if (!works) ...[
                const SizedBox(height: CcDims.gap12),
                Text(l.discogsKeyWhere),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _open,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(l.discogsOpenPage),
                  ),
                ),
              ],
              const SizedBox(height: CcDims.gap12),
              TextField(
                controller: _field,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l.discogsKeyTitle,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  hintText: key == null ? l.discogsKeyHint : '**********$last',
                  errorText: key != null && key.refused ? l.discogsKeyRefused : null,
                  errorMaxLines: 4,
                ),
              ),
              if (works) ...[
                const SizedBox(height: CcDims.gap8),
                Row(
                  spacing: CcDims.gap8,
                  children: [
                    Icon(Icons.check_rounded, color: context.cc.accent),
                    Expanded(child: Text(l.discogsKeyWorks)),
                  ],
                ),
              ],
              const SizedBox(height: CcDims.gap12),
              Wrap(
                spacing: CcDims.gap8,
                runSpacing: CcDims.gap8,
                children: [
                  FilledButton(onPressed: _busy ? null : _test, child: Text(l.discogsKeyTest)),
                  if (key != null)
                    TextButton(
                      onPressed: _busy ? null : () => ref.read(discogsKeyOpsProvider).remove(),
                      child: Text(l.dislikesRemove),
                    ),
                ],
              ),
              const Divider(height: CcDims.gap16 * 2),
              const GenreRecheckSection(),
            ],
          ),
        ),
      ),
    );
  }
}
