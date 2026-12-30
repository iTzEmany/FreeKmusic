import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../services/online/catalog/artist_link_resolver.dart';
import '../../services/online/enrich/credit_roles.dart';
import '../../core/online/credits.dart';
import '../theme/tokens.dart';
import 'artist_avatar.dart';
import 'artist_link_open.dart';
import 'panel_shell.dart';

const _maxRows = 8;

/// Details and credits of a track: presentation only (the data comes from the
/// caller). Every name opens the artist page, like `ArtistLinks`.
class CreditsSection extends ConsumerStatefulWidget {
  const CreditsSection(this.credits, this.details, {super.key, this.panel = false, this.deezerBpm = false});

  final List<TrackCredit> credits;
  final TrackDetails? details;

  /// The credits panel's look: label/value details, people under headings.
  final bool panel;

  /// Show the BPM of Deezer, for a song only received: its own details, with the source of the value, show none.
  final bool deezerBpm;

  /// People after merging the roles of each.
  static int peopleCount(List<TrackCredit> credits) => _rows(credits).length;

  /// Whether there is anything to show.
  static bool hasContent(List<TrackCredit> credits, TrackDetails? details, {bool deezerBpm = false}) =>
      credits.isNotEmpty ||
      (details != null && detailLines(null, details, deezerBpm: deezerBpm).isNotEmpty);

  @override
  ConsumerState<CreditsSection> createState() => _CreditsSectionState();
}

/// The short detail lines; with a null [l] only their presence is meaningful.
List<String> detailLines(AppLocalizations? l, TrackDetails d, {bool deezerBpm = false}) {
  String join(List<String?> parts) =>
      parts.whereType<String>().where((s) => s.isNotEmpty).join(', ');
  String? kind(String? k) => switch (k) {
    null || '' => null,
    'album' => l?.kindAlbum ?? k,
    'single' => l?.creditsKindSingle ?? k,
    'ep' => l?.creditsKindEp ?? k,
    _ => k,
  };
  return [
    join([
      if (deezerBpm && d.bpm != null)
        l?.traitValue(l.traitBpm(d.bpm!.round()), l.traitSource('deezer')) ?? 'BPM',
      d.label == null || d.label!.isEmpty
          ? null
          : '${l?.creditsLabel ?? ''}: ${d.label}',
      d.copyright,
    ]),
    join([
      d.digitalReleaseDate == null
          ? null
          : '${l?.creditsDigitalRelease ?? ''}: ${d.digitalReleaseDate}',
      d.physicalReleaseDate == null
          ? null
          : '${l?.creditsPhysicalRelease ?? ''}: ${d.physicalReleaseDate}',
      kind(d.recordType),
    ]),
    join([
      if (d.rank != null) '${l?.creditsRank ?? ''}: ${d.rank}',
      if (d.albumFans != null) '${l?.creditsAlbumFans ?? ''}: ${d.albumFans}',
    ]),
    if (d.explicit == true) l?.creditsExplicit ?? 'explicit',
  ].where((s) => s.isNotEmpty).toList();
}

/// The panel's label/value rows.
List<(String, String)> _detailPairs(AppLocalizations l, TrackDetails d, {required bool deezerBpm}) => [
  if (deezerBpm && d.bpm != null) (l.creditsBpm, l.traitValue('${d.bpm!.round()}', l.traitSource('deezer'))),
  if (d.label?.isNotEmpty ?? false) (l.creditsLabel, d.label!),
  if (d.copyright?.isNotEmpty ?? false) (l.creditsCopyright, d.copyright!),
  if (d.digitalReleaseDate != null) (l.creditsDigitalRelease, _date(l, d.digitalReleaseDate!)),
  if (d.physicalReleaseDate != null) (l.creditsPhysicalRelease, _date(l, d.physicalReleaseDate!)),
  // The record type as `detailLines` words it.
  for (final s in detailLines(l, TrackDetails(recordType: d.recordType))) (l.creditsType, s),
  if (d.rank != null) (l.creditsRank, '${d.rank}'),
  if (d.albumFans != null) (l.creditsAlbumFans, '${d.albumFans}'),
  if (d.explicit == true) (l.creditsContent, l.creditsExplicit),
];

/// A full date in the locale's medium form; a partial one («1975», «1975-11») stays as it is.
String _date(AppLocalizations l, String raw) {
  final date = DateTime.tryParse(raw);
  // The round trip rejects what `tryParse` rolls over («0000-00-00»).
  return date == null || raw.length != 10 || !date.toIso8601String().startsWith(raw)
      ? raw
      : DateFormat.yMMMd(l.localeName).format(date);
}

/// One person, all the roles they have.
typedef _Row = ({String name, List<String> roles, CreditGroup group});

List<_Row> _rows(List<TrackCredit> credits) {
  final byKey = <String, ({String name, List<String> roles})>{};
  for (final c in credits) {
    final e = byKey.putIfAbsent(
      c.nameKey,
      () => (name: c.name, roles: <String>[]),
    );
    if (!e.roles.contains(c.role)) e.roles.add(c.role);
  }
  final rows = [
    for (final e in byKey.values)
      (name: e.name, roles: e.roles, group: creditGroup(e.roles.first)),
  ];
  // Stable: names keep their order inside a group.
  return [
    for (final g in CreditGroup.values) ...rows.where((r) => r.group == g),
  ];
}

class _CreditsSectionState extends ConsumerState<CreditsSection> {
  bool _all = false;

  void _showAll() => setState(() => _all = true);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: cc.textMuted);
    final rows = _rows(widget.credits);
    final shown = _all ? rows : rows.take(_maxRows).toList();
    if (widget.panel) return _panelBody(context, rows, shown);
    final lines = widget.details == null
        ? const <String>[]
        : detailLines(l, widget.details!, deezerBpm: widget.deezerBpm);
    CreditGroup? last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: CcDims.gap4),
            child: Text(s, style: muted),
          ),
        for (final r in shown) ...[
          if (r.group != last)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap12, bottom: CcDims.gap4),
              child: Text(
                creditGroupTitle(l, last = r.group),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          _NameRow(r),
        ],
        if (rows.length > _maxRows && !_all)
          TextButton(
            onPressed: _showAll,
            child: Text(l.creditsShowAll),
          ),
      ],
    );
  }
}

extension on _CreditsSectionState {
  Widget _panelBody(BuildContext context, List<_Row> rows, List<_Row> shown) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final details = widget.details;
    CreditGroup? last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (details != null)
          for (final (label, value) in _detailPairs(l, details, deezerBpm: widget.deezerBpm))
            MergeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: CcDims.gap48),
                padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: context.cc.separator)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: CcDims.gap16,
                    children: [
                      Text(label, style: theme.bodyMedium),
                      Text(value, style: theme.bodyLarge, textAlign: TextAlign.end),
                    ],
                  ),
                ),
              ),
            ),
        if (rows.isNotEmpty) _peopleHeading(context, rows.length),
        for (final r in shown) ...[
          if (r.group != last)
            // More air above a role than between two people.
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap16, bottom: CcDims.gap4),
              child: PanelSubhead(creditGroupTitle(l, last = r.group)),
            ),
          _NameRow(r, panel: true),
        ],
        if (rows.length > shown.length)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48)),
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: _showAll,
              child: Text(l.onlineShowAllCount(rows.length)),
            ),
          ),
      ],
    );
  }

  /// «Persone» and their count, quieter than a panel section.
  Widget _peopleHeading(BuildContext context, int count) {
    final theme = Theme.of(context).textTheme;
    final style = theme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation.weight(700)],
    );
    return MergeSemantics(
      child: Semantics(
        header: true,
        headingLevel: 1,
        child: Padding(
          padding: const EdgeInsets.only(top: CcDims.gap18),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: CcDims.gap8,
            children: [
              Text(context.l10n.creditsPeople, style: style),
              Text('$count', style: theme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameRow extends ConsumerWidget {
  const _NameRow(this.row, {this.panel = false});

  final _Row row;

  /// The panel's look: avatar, bold name, chevron to the artist page.
  final bool panel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final roles = row.roles.map((r) => creditRoleLabel(l, r)).join(', ');
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(row.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: panel ? theme.bodyLarge : null),
        Text(
          roles,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: (panel ? theme.bodyMedium : theme.bodySmall)?.copyWith(color: cc.textMuted),
        ),
      ],
    );
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label: '${l.creditsOpenArtist(row.name)}, $roles',
      onTap: () => openArtistLink(context, ref, ArtistName(row.name)),
      child: InkWell(
        onTap: () => openArtistLink(context, ref, ArtistName(row.name)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CcDims.gap48),
          child: panel
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
                  child: Row(
                    spacing: CcDims.gap12,
                    children: [
                      ArtistAvatar(name: row.name, size: 40),
                      Expanded(child: text),
                      Icon(Icons.chevron_right_rounded, color: cc.textMuted),
                    ],
                  ),
                )
              : Align(alignment: AlignmentDirectional.centerStart, child: text),
        ),
      ),
    );
  }
}
