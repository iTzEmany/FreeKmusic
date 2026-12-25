part of 'jam_player.dart';

/// Participants shown by avatar; the rest is «+N».
const jamHeaderMaxShown = 4;

/// Top of the Jam player: close, «Jam di …» with the people (tap for the
/// list), «Invita» (host) and ⋮.
class JamHeader extends ConsumerWidget {
  const JamHeader({
    super.key,
    required this.jam,
    required this.isHost,
    required this.onEnd,
    this.unreachable = const [],
  });

  /// Remote guests the host has not heard from for a while.
  final List<String> unreachable;
  final JamState jam;
  final bool isHost;
  final VoidCallback onEnd;

  List<JamParticipant> get _people => [
    ...jam.participants.where((p) => p.id == jam.hostDeviceId),
    ...jam.participants.where((p) => p.id != jam.hostDeviceId),
  ];

  String _label(BuildContext context, JamParticipant p) {
    final l = context.l10n;
    if (p.id == jam.hostDeviceId) return '${p.name} (${l.jamHostTag})';
    return unreachable.contains(p.id) ? '${p.name} (${l.jamMemberUnreachable})' : p.name;
  }

  Future<void> _confirmEnd(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final l = ctx.l10n;
        final cc = ctx.cc;
        final guests = (jam.participants.length - 1).clamp(0, 99);
        const min = Size(64, 48);
        return AlertDialog(
          title: Text(l.jamEndConfirmTitle),
          content: Text(l.jamEndConfirmBody(guests)),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: cc.accentSoft,
                minimumSize: min,
              ),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: cc.danger,
                minimumSize: min,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.jamEndConfirmAction),
            ),
          ],
        );
      },
    );
    if (ok == true) onEnd();
  }

  Future<void> _share(BuildContext context, WidgetRef ref, String videoId) async {
    final url = 'https://music.youtube.com/watch?v=$videoId';
    try {
      await ref.read(externalShareProvider).shareText(url);
    } catch (e, st) {
      // Linux has no share sheet: the link goes to the clipboard.
      AppLog.w('jam: could not share the link', e, st);
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) showMsg(context, context.l10n.copied);
    }
  }

  void _menu(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cur = jam.current;
    final artists = cur == null ? const <Never>[] : jamArtists(cur, ref);
    final asked = ref.read(jamRequestListProvider);
    final heart = cur == null ? null : jamHeartOf(context, ref, cur, ref.read(jamItemRowProvider(cur.id)));
    showCcActionSheet<String>(
      context: context,
      title: cur?.title ?? l.jamTitle,
      groups: [
        [
          if (asked.requests.isNotEmpty)
            CcAction(
              icon: Icons.person_add_alt_1_rounded,
              label: l.jamRequestsTitleCount(asked.waiting),
              onTap: () => ref.read(jamRequestsOpenProvider.notifier).open(),
            ),
          if (cur != null)
            CcAction(
              icon: Icons.info_outline_rounded,
              label: l.jamTrackDetails,
              onTap: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(builder: (_) => JamTrackInfoScreen(itemId: cur.id)),
              ),
            ),
          if (artists.isNotEmpty)
            CcAction(
              icon: Icons.person_outline_rounded,
              label: l.goToArtist,
              onTap: () => goToArtists(context, ref, artists),
            ),
          if (ref.read(jamOutputHereProvider) && ref.read(equalizerProvider) != null)
            CcAction(
              icon: Icons.equalizer_rounded,
              label: l.equalizer,
              onTap: () => ShellNav.openOnTop<void>(context, ref, const EqualizerScreen()),
            ),
          // No row and no reason to give: nothing to offer.
          if (heart != null && (heart.enabled || heart.offNote != null))
            CcAction(
              icon: (heart.row?.isFavorite ?? false) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              label: (heart.row?.isFavorite ?? false) ? l.removeFromFavorites : l.bulkAddToFavorites,
              disabledNote: heart.offNote,
              onTap: heart.enabled ? () => toggleJamHeart(context, ref, cur!) : null,
            ),
          if (cur != null && cur.selfFetchable)
            CcAction(
              icon: Icons.share_rounded,
              label: l.jamShareLink,
              onTap: () => _share(context, ref, cur.videoId!),
            ),
        ],
        [
          if (isHost)
            CcAction(
              icon: Icons.close_rounded,
              label: l.jamEndForAll,
              destructive: true,
              onTap: () => _confirmEnd(context),
            )
          else
            CcAction(icon: Icons.logout_rounded, label: l.jamLeave, destructive: true, onTap: onEnd),
        ],
      ],
    );
  }

  // The roster of the moment the sheet opens.
  void _showPeople(BuildContext context) => showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final p in _people)
            ListTile(
              leading: ExcludeSemantics(child: JamAvatar(name: p.name, size: 40)),
              title: Text(_label(context, p)),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final ps = _people;
    final hostName = ps.where((p) => p.id == jam.hostDeviceId).firstOrNull?.name ?? '';
    final title = hostName.isEmpty ? l.jamTitle : l.jamOfHost(hostName);
    final shown = ps.take(jamHeaderMaxShown).toList();
    final extra = ps.length - shown.length;
    // At big text «Invita» is its icon: the title keeps its room.
    final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final heading = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: cc.text),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          IconButton(
            tooltip: l.back,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ps.isEmpty
                ? heading
                : Semantics(
                    container: true,
                    button: true,
                    excludeSemantics: true,
                    label: '$title. ${l.jamParticipantsLabel(ps.length, ps.map((p) => _label(context, p)).join(', '))}',
                    onTap: () => _showPeople(context),
                    child: InkWell(
                      onTap: () => _showPeople(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            heading,
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (final (i, p) in shown.indexed)
                                  // Overlapped by 7 dp, as a pile.
                                  Align(
                                    widthFactor: i == shown.length - 1 ? 1 : 0.7,
                                    child: JamAvatar(name: p.name, size: 24),
                                  ),
                                const SizedBox(width: CcDims.gap6),
                                Flexible(
                                  child: Text(
                                    [if (extra > 0) '+$extra', l.jamPeopleShort(ps.length)].join(', '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          const JamRequestsCounter(),
          // Only the host can invite.
          if (isHost)
            bigText
                ? IconButton(
                    tooltip: l.jamInviteShort,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    onPressed: () => JamInviteSheet.show(context),
                  )
                : TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: cc.textMuted,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
                    ),
                    onPressed: () => JamInviteSheet.show(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                    label: Text(l.jamInviteShort),
                  ),
          IconButton(
            tooltip: l.moreActions,
            icon: Icon(CatalogAction.more.icon),
            onPressed: () => _menu(context, ref),
          ),
        ],
      ),
    );
  }
}
