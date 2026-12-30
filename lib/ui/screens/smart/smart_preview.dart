import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/smart_playlist_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../data/rules/rule_ast.dart' show NumOp;
import '../../../providers/device_inventory_providers.dart';
import '../../../providers/share_providers.dart';
import '../../../providers/smart_preview_providers.dart';
import '../../theme/tokens.dart';
import 'smart_filter_model.dart';
import 'smart_filter_widgets.dart';

/// What a card is called on a «Corrisponde a» chip: its field or flag and what it asks for
/// («Anno ≥ 2010»), so two cards of one field differ. A device shows its name, never its id.
String smartCardLabel(AppLocalizations l, FilterCard c, String Function(String id) deviceName) {
  final name = c.field != null
      ? filterFieldLabel(l, c.field!)
      : filterSpecLabel(l, FilterSpec.flag(c.flag!));
  final f = c.from.trim(), t = c.to.trim();
  final v = switch (c.kind) {
    FilterKind.text => c.text.trim(),
    FilterKind.device => deviceName(c.text.trim()),
    FilterKind.list => c.values.map((v) => valueLabel(l, c.field!, v)).join(', '),
    FilterKind.age => '${c.recent ? '<' : '>'} $f',
    FilterKind.number when f.isNotEmpty && t.isNotEmpty => '$f–$t',
    FilterKind.number when f.isNotEmpty => '${switch (c.op) { NumOp.eq => '=', NumOp.gt => '>', _ => '≥' }} $f',
    FilterKind.number when t.isNotEmpty => '${c.op == NumOp.lt ? '<' : '≤'} $t',
    _ => '',
  };
  return '${c.exclude ? '− ' : ''}$name${v.isEmpty ? '' : c.kind == FilterKind.text || c.kind == FilterKind.list || c.kind == FilterKind.device ? ': $v' : ' $v'}';
}

/// The first 30 tracks of the rule being edited, live. With [cards] (2+ complete cards of an
/// «Almeno una» rule) each row lists the cards it satisfies.
class SmartPreview extends ConsumerStatefulWidget {
  const SmartPreview({
    super.key,
    required this.rules,
    required this.sort,
    required this.limit,
    this.cards = const [],
  });

  final String rules;
  final SmartSort sort;
  final int? limit;
  final List<FilterCard> cards;

  @override
  ConsumerState<SmartPreview> createState() => _SmartPreviewState();
}

class _SmartPreviewState extends ConsumerState<SmartPreview> {
  var _open = true;

  /// The last answer, kept while a newer one is computed (no spinner on every key).
  List<({String title, String artist, List<String> matches})>? _last;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: const Key('smart-preview-toggle'),
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          title: Text(l.smartPreviewTitle),
          trailing: Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
          onTap: () => setState(() => _open = !_open),
        ),
        if (_open) ..._body(context),
      ],
    );
  }

  List<Widget> _body(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    // Only a device card needs the device lists.
    final hasDevice = widget.cards.any((c) => c.kind == FilterKind.device);
    final trusted = hasDevice ? ref.watch(trustedDevicesProvider) : null;
    final inv = {
      if (hasDevice) for (final d in ref.watch(deviceInventoriesProvider).value ?? const []) d.deviceId: d.name,
    };
    String deviceName(String id) => trusted?.byId(id)?.name ?? inv[id] ?? l.smartDeviceUnknown;
    final async = ref.watch(smartPreviewProvider((
      rules: widget.rules,
      sort: widget.sort,
      limit: widget.limit,
      cards: [for (final c in widget.cards) ?c.toExpr()?.canonical].join('\n'),
    )));
    final rows = async.value;
    if (rows != null) {
      _last = [
        for (final r in rows)
          (
            title: r.track.title,
            artist: r.track.artist ?? '',
            matches: [
              for (final i in r.cards)
                if (i < widget.cards.length) smartCardLabel(l, widget.cards[i], deviceName),
            ],
          ),
      ];
    }
    if (async.hasError && rows == null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
          child: Text(l.smartPreviewError, style: theme.bodyMedium?.copyWith(color: cc.error)),
        ),
      ];
    }
    final last = _last;
    if (last == null) {
      return [
        Padding(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: Center(
            child: Semantics(
              label: l.smartPreviewLoading,
              child: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          ),
        ),
      ];
    }
    if (last.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
          child: Text(l.smartPreviewEmpty, style: theme.bodyMedium),
        ),
      ];
    }
    return [for (final r in last) _PreviewRow(title: r.title, artist: r.artist, matches: r.matches)];
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.title, required this.artist, required this.matches});

  final String title;
  final String artist;
  final List<String> matches;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final matchText = matches.isEmpty ? '' : l.smartPreviewMatches(matches.join(', '));
    return Semantics(
      container: true,
      label: [title, if (artist.isNotEmpty) artist, if (matchText.isNotEmpty) matchText].join(', '),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
                if (artist.isNotEmpty)
                  Text(artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(color: cc.textMuted)),
                if (matches.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: CcDims.gap4),
                    child: Wrap(
                      spacing: CcDims.gap4,
                      runSpacing: CcDims.gap4,
                      children: [
                        for (final m in matches)
                          DecoratedBox(
                            decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rChip)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                              child: Text(m, style: theme.bodySmall?.copyWith(fontSize: 12, color: cc.text)),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
