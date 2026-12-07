import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/db/app_database.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/folder_actions.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../widgets/confirm.dart';
import '../../../widgets/cover_picker_sheet.dart';
import '../../../widgets/show_msg.dart';
import '../../track_edit_dialog.dart';
import '../better_version_sheet.dart';
import 'check_hooks.dart';

/// What a row or a section does, each one then refreshes the counts. The context may be gone after an
/// await (the section was closed): every message checks `mounted` first.
class CheckActions {
  const CheckActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  LibraryCheckActions get _ops => ref.read(libraryCheckActionsProvider);

  void _say(String text) {
    if (context.mounted) showMsg(context, text);
  }

  /// «Cerca tutti»: enrichment of the whole section (nothing found: the retry with the second opinion).
  Future<void> searchAll(LibraryCheckSection s, List<Track> rows) async {
    final l = context.l10n;
    final ops = _ops;
    final ids = [for (final t in rows) t.id];
    final started = s == LibraryCheckSection.nothingFound
        ? await ops.retry(ids.toSet())
        : ops.enrich(ids, onFinished: ops.refresh);
    _say(started ? l.reviewRetryStarted(ids.length) : l.enrichBusy);
  }

  /// «Ignora…»: after the question, the rows leave the section (nothing found: «Va bene così»; else hidden).
  Future<void> ignoreAll(LibraryCheckSection s, List<Track> rows) async {
    final l = context.l10n;
    final dismiss = s == LibraryCheckSection.nothingFound;
    final ok = await showConfirm(
      context,
      title: l.lcheckIgnoreTitle(rows.length),
      body: l.lcheckIgnoreBody,
      confirmLabel: dismiss ? l.lcheckDismiss : l.lcheckHide,
    );
    if (!ok) return;
    final ops = _ops;
    final ids = {for (final t in rows) t.id};
    await (dismiss ? ops.dismiss(ids) : ops.hide(ids));
    ops.refresh();
    _say(l.lcheckDismissed(ids.length));
  }

  Future<void> hide(Track t) async {
    final text = context.l10n.lcheckHidden(1);
    final ops = _ops;
    await ops.hide({t.id});
    ops.refresh();
    _say(text);
  }

  Future<void> dismiss(Track t) async {
    final l = context.l10n;
    final ops = _ops; // the snackbar outlives this section
    await ops.dismiss({t.id});
    ops.refresh();
    if (context.mounted) {
      showUndoSnack(context, l.lcheckDismissed(1), () async {
        await ops.undismiss({t.id});
        ops.refresh();
      });
    }
  }

  Future<void> retry(Track t) async {
    final l = context.l10n;
    final ops = _ops;
    _say(await ops.retry({t.id}) ? l.reviewRetryStarted(1) : l.enrichBusy);
  }

  /// «Ritrova»: scan the library folders again; a file moved inside them is found by the scan.
  Future<void> relocate() async {
    _say(context.l10n.lcheckRescanStarted);
    final ops = _ops;
    await scanWithPermission(ref);
    ops.refresh();
  }

  Future<void> removeMany(LibraryCheckSection s, List<Track> rows) async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.lcheckRemoveTitle(rows.length),
      body: s == LibraryCheckSection.unavailable
          ? l.lcheckRemoveBodyStreams
          : l.lcheckRemoveBodyFiles,
      confirmLabel: l.removeFromLibrary,
      destructive: true,
    );
    if (!ok) return;
    final ops = _ops;
    final n = await ops.remove(rows);
    ops.refresh();
    _say(l.lcheckRemoved(n));
  }

  Future<void> cover(Track t) async {
    final ops = _ops;
    await showCoverPicker(
      context,
      save: (covers, bytes, mime) => covers.setTrackCover(t.id, bytes, mime),
      online: (t.album ?? '').trim().isEmpty
          ? null
          : (album: t.album!, artist: t.artist ?? ''),
    );
    ops.refresh();
  }

  Future<void> preview(Track t) async {
    final ops = _ops;
    await CheckHooks.of(context).preview(context, t);
    ops.refresh();
  }

  Future<void> edit(Track t) async {
    final ops = _ops;
    await showTrackEditDialog(context, t);
    ops.refresh();
  }

  Future<void> betterVersion(Track t) => showBetterVersionSheet(context, t);

  /// The primary button of a row: the one thing to do about this problem.
  Future<void> primary(LibraryCheckSection s, Track t) => switch (s) {
    LibraryCheckSection.nothingFound => retry(t),
    LibraryCheckSection.noCover => cover(t),
    LibraryCheckSection.missing => relocate(),
    LibraryCheckSection.lowQuality => betterVersion(t),
    _ => preview(t),
  };
}
