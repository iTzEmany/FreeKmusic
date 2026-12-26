import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart';
import '../../../providers/player_streams.dart' show audioHandlerProvider;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/show_msg.dart';
import '../now_playing/now_playing_screen.dart' show openPlayer;
import '../now_playing/player_panels.dart';
import 'registry/settings_entry.dart';
import 'registry/settings_search.dart';
import 'registry/settings_titles.dart';
import 'settings_group.dart';

/// What the search of the settings found, one panel per page in the order of the index, then
/// what lives outside the pages; or the words to try when there is nothing.
class SettingsSearchResults extends StatelessWidget {
  const SettingsSearchResults({
    super.key,
    required this.query,
    required this.hits,
    required this.entries,
    required this.pages,
    required this.tries,
    required this.onTap,
    required this.onTry,
  });

  final String query;
  final List<SettingsHit> hits;

  /// The registry, for the panel titles.
  final List<SettingsEntry> entries;
  final List<SettingsPage> pages;

  /// Words proposed when [hits] is empty; each one finds something.
  final List<String> tries;
  final ValueChanged<SettingsHit> onTap;
  final ValueChanged<String> onTry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (hits.isEmpty) return _none(context, l);
    final extras = [for (final h in hits) if (h.extra != null) h];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin + CcDims.gap4),
          child: Semantics(
            liveRegion: true,
            child: Text(l.settingsSearchCount(hits.length), style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
        for (final page in pages)
          if (hits.any((h) => h.page == page))
            _panel(context, settingsPageTitle(l, page), [for (final h in hits) if (h.page == page) h]),
        if (extras.isNotEmpty) _panel(context, null, extras),
      ],
    );
  }

  Widget _panel(BuildContext context, String? title, List<SettingsHit> rows) =>
      SettingsGroup(title: title, children: [for (final hit in rows) _row(context, hit)]);

  Widget _row(BuildContext context, SettingsHit hit) {
    final l = context.l10n;
    final entry = hit.entry;
    final under = [
      ?(entry == null ? hit.extra!.changedFrom(l) : _path(l, entry)),
      if (hit.foundAs != null) l.settingsSearchFoundAs(hit.foundAs!),
    ].join('\n');
    return MergeSemantics(
      child: ListTile(
        key: ValueKey('settings-result-${hit.id}'),
        title: Text.rich(_marked(context, hit)),
        subtitle: under.isEmpty ? null : Text(under),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => onTap(hit),
      ),
    );
  }

  String _path(AppLocalizations l, SettingsEntry e) {
    final panel = [for (final o in entries) if (o.page == e.page && o.section == e.section) o];
    return {
      settingsPageTitle(l, e.page),
      if (e.advanced != null) settingsAdvancedTitle(l, e.advanced!),
      ?settingsSectionTitle(l, e.section, panel),
    }.join(' › ');
  }

  TextSpan _marked(BuildContext context, SettingsHit hit) {
    final title = hit.title;
    final mark = TextStyle(
      color: context.cc.accentText,
      fontWeight: FontWeight.w800,
      fontVariations: const [FontVariation.weight(800)],
      decoration: TextDecoration.underline,
      decorationColor: context.cc.accentText,
      decorationThickness: 2,
    );
    var at = 0;
    final spans = <TextSpan>[];
    for (final (start, end) in hit.marks ?? const <(int, int)>[]) {
      spans
        ..add(TextSpan(text: title.substring(at, start)))
        ..add(TextSpan(text: title.substring(start, end), style: mark));
      at = end;
    }
    spans.add(TextSpan(text: title.substring(at)));
    return TextSpan(children: spans);
  }

  Widget _none(BuildContext context, AppLocalizations l) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap24),
    child: Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            l.settingsSearchNone(query),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: CcDims.gap16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [
            for (final word in tries)
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.square(CcDims.gap48)),
                onPressed: () => onTry(word),
                child: Text(word),
              ),
          ],
        ),
      ],
    ),
  );
}

/// The settings changed outside the settings: goes where each one is changed. The player and its
/// lyrics need a song.
void openSettingsShortcut(BuildContext context, WidgetRef ref, String id) {
  if (id == 'ListSort') {
    // One «Ordina per» per page of the Library: say where it is, on the page of buttons.
    showMsg(context, context.l10n.settingsSearchListSortHint);
    // Asks first if a page there guards unsaved edits.
    ShellNav.popToRoot(ref.read(tabNavigatorKeysProvider)[NavTab.library.index].currentState);
    ref.read(navIndexProvider.notifier).set(NavTab.library.index);
    return;
  }
  if (ref.read(audioHandlerProvider).currentTrack == null) {
    showMsg(context, context.l10n.settingsSearchNeedsTrack);
    return;
  }
  if (id == 'Romanization') {
    showPlayerPanels(Navigator.of(context, rootNavigator: true).context, PlayerPanel.lyrics);
  } else {
    openPlayer(context);
  }
}
