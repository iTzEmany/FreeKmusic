import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/follow_ops.dart';
import '../../../providers/releases_providers.dart';
import '../../../core/online/ytm_artist.dart';
import '../../../core/artist_key.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../online/artist_picker_sheet.dart' show lookupYtmArtist;
import '../../widgets/show_msg.dart';

/// «Segui» / «Segui già» on the page of a library artist: followed when a followed artist has the same
/// name, or is the one picked for that name (ヨアソビ -> YOASOBI).
class LibraryFollowButton extends ConsumerStatefulWidget {
  const LibraryFollowButton({super.key, required this.name});

  final String name;

  @override
  ConsumerState<LibraryFollowButton> createState() => _LibraryFollowState();
}

class _LibraryFollowState extends ConsumerState<LibraryFollowButton> {
  bool _busy = false;

  /// Looks the artist up by name and follows the one found (or picked among a few).
  Future<void> _follow(String? lookupKey) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = context.l10n;
    final ops = ref.read(followOpsProvider);
    try {
      final artist = await lookupYtmArtist(context, ref, widget.name);
      if (artist == null) return;
      await (lookupKey == null ? ops.follow(artist) : ops.followPicked(lookupKey, widget.name, artist));
      if (mounted) showMsg(context, l.followedNow(artist.name));
    } on Object catch (e, st) {
      AppLog.w('follow from the library failed', e, st);
      if (mounted) showMsg(context, l.loadFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The full name: `artistKey` would read «Earth, Wind & Fire» as «Earth», so such a name has no saved lookup.
    final want = matchKey(widget.name);
    final key = want.isNotEmpty && artistKey(widget.name) == want ? want : null;
    final saved = key == null ? null : ref.watch(artistLookupProvider(key)).value;
    final savedId = saved != null && matchKey(saved.name) == want ? saved.ytmId : null;
    final match = want.isEmpty
        ? null
        : ref
              .watch(followedArtistsProvider)
              .value
              ?.where((a) => matchKey(a.name) == want || a.ytmId == savedId)
              .firstOrNull;
    if (match != null) {
      return FollowButton(artist: YtmArtistRef(id: match.ytmId, name: match.name));
    }
    return OutlinedButton.icon(
      key: const ValueKey('follow-button'),
      onPressed: _busy ? null : () => _follow(key),
      icon: const Icon(Icons.add_rounded),
      label: Text(context.l10n.followAction),
    );
  }
}

/// «Segui» / «Segui già» on the page of an artist of YouTube Music; stopping
/// asks first.
class FollowButton extends ConsumerWidget {
  const FollowButton({super.key, required this.artist});

  final YtmArtistRef artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final followed = ref.watch(isFollowedProvider(artist.id)).value ?? false;
    if (!followed) {
      return OutlinedButton.icon(
        key: const ValueKey('follow-button'),
        onPressed: () => ref.read(followOpsProvider).follow(artist),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.followAction),
      );
    }
    return OutlinedButton.icon(
      key: const ValueKey('following-button'),
      style: OutlinedButton.styleFrom(foregroundColor: context.cc.accentText),
      onPressed: () async {
        final ok = await showConfirm(
          context,
          title: l.followStopTitle(artist.name),
          body: l.followStopBody,
          confirmLabel: l.followStop,
          destructive: true,
        );
        if (ok) await ref.read(followOpsProvider).unfollow(artist.id);
      },
      icon: const Icon(Icons.check_rounded),
      label: Text(l.followingAction),
    );
  }
}
