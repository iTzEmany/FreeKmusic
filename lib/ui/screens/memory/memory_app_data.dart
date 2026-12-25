import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart' show safeTagWriterProvider;
import '../../../providers/memory_providers.dart';
import '../../../providers/stream_providers.dart' show streamCacheUsedProvider;
import '../../../services/backup/restore_service.dart' show deleteBeforeRestoreCopy;
import '../../../services/memory/app_data.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_image.dart' show coverIndexProvider;
import '../../../core/text/format_utils.dart';
import '../../widgets/section_header.dart';
import 'memory_widgets.dart';
import '../../widgets/show_msg.dart';

String _label(AppLocalizations l, AppDataKind k) => switch (k) {
  AppDataKind.covers => l.memoryCovers,
  AppDataKind.database => l.memoryDatabase,
  AppDataKind.imageMemory => l.memoryImageMemory,
  AppDataKind.jamCache => l.memoryJamCache,
  AppDataKind.searchCache => l.memorySearchCache,
  AppDataKind.catalogCache => l.memoryCatalogCache,
  AppDataKind.suggestions => l.memorySuggestions,
  AppDataKind.blurCopies => l.memoryBlurCopies,
  AppDataKind.tagBackups => l.memoryTagBackups,
  AppDataKind.beforeRestore => l.memoryBeforeRestore,
  AppDataKind.log => l.memoryLog,
  AppDataKind.podcasts => l.memoryPodcasts,
  AppDataKind.radio => l.memoryRadio,
  AppDataKind.spectra => l.memorySpectra,
};

/// Rows under 1 MB are not listed.
const _minBytes = 1024 * 1024;

/// «Dati dell'app»: what the app keeps besides the music, and «Svuota cache».
class MemoryAppDataSection extends ConsumerWidget {
  const MemoryAppDataSection({super.key});

  /// Asks first, naming the consequence; cancel clears nothing.
  Future<void> _confirmAndRun(
    BuildContext context, {
    required String title,
    required String body,
    required Future<String> Function() run,
  }) async {
    final l = context.l10n;
    if (!await showConfirm(
      context,
      title: title,
      body: body,
      confirmLabel: l.streamCacheClear,
    )) {
      return;
    }
    String msg;
    try {
      msg = await run();
    } on Object catch (e, st) {
      AppLog.e('clearing a cache failed', e, st);
      msg = l.memoryClearFailed;
    }
    if (!context.mounted) return;
    showMsg(context, msg);
  }

  Widget _cacheRow(
    BuildContext context,
    String title,
    String hint,
    int bytes,
    VoidCallback onClear,
  ) => WeightRow(
    title: title,
    subtitle: hint,
    bytes: bytes,
    trailing: TextButton(
      onPressed: bytes > 0 ? onClear : null,
      // 32 high to see, 48 to touch.
      style: TextButton.styleFrom(
        padding: const EdgeInsets.only(left: CcDims.gap8),
        minimumSize: const Size(kMinInteractiveDimension, CcDims.gap32),
        tapTargetSize: MaterialTapTargetSize.padded,
        alignment: Alignment.centerRight,
        disabledForegroundColor: context.cc.textMuted,
      ),
      child: Text(context.l10n.streamCacheClear),
    ),
  );

  Widget _caches(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    List<AppDataItem> items,
  ) {
    final locale = l.localeName;
    int of(bool Function(AppDataItem) f) =>
        items.where(f).fold(0, (n, i) => n + i.bytes);
    final general = of((i) => clearableKinds.contains(i.kind));
    final covers = of((i) => i.kind == AppDataKind.covers);
    final stream = ref.watch(streamCacheUsedProvider).value ?? 0;
    final tagCopies = of((i) => i.kind == AppDataKind.tagBackups);
    final beforeRestore = of((i) => i.kind == AppDataKind.beforeRestore);
    final actions = ref.read(memoryActionsProvider);
    // The container outlives the page: popping Memoria mid-clear must not fail the invalidate.
    final container = ProviderScope.containerOf(context);
    return Column(
      children: [
        _cacheRow(
          context,
          l.memoryCacheGeneral,
          l.memoryCacheHint,
          general,
          () => _confirmAndRun(
            context,
            title: l.memoryClearGeneralTitle,
            body: l.memoryClearGeneralBody,
            run: () async {
              final r = await actions.clearCaches();
              container.invalidate(appDataUsageProvider);
              final size = formatBytes(r.freedBytes, locale);
              return r.jamSkipped
                  ? l.memoryClearedJamKept(size)
                  : l.memoryCleared(size);
            },
          ),
        ),
        _cacheRow(
          context,
          l.memoryCovers,
          l.memoryCoversHint,
          covers,
          () => _confirmAndRun(
            context,
            title: l.confirmClearCoversTitle,
            body: l.confirmClearCoversBody,
            run: () async {
              await actions.clearCovers();
              container.invalidate(coverIndexProvider);
              container.invalidate(appDataUsageProvider);
              return l.coverCacheCleared;
            },
          ),
        ),
        _cacheRow(
          context,
          l.memoryStreamCache,
          l.memoryStreamCacheHint,
          stream,
          () => _confirmAndRun(
            context,
            title: l.memoryClearStreamTitle,
            body: l.memoryClearStreamBody,
            run: () async {
              await actions.clearStreaming();
              return l.streamCacheCleared;
            },
          ),
        ),
        _cacheRow(
          context,
          l.memoryTagCopies,
          l.memoryTagBackupsHint,
          tagCopies,
          () => _confirmAndRun(
            context,
            title: l.memoryClearTagCopiesTitle,
            body: l.memoryClearTagCopiesBody,
            run: () async {
              await (await ref.read(safeTagWriterProvider.future)).clearBackups();
              container.invalidate(appDataUsageProvider);
              return l.memoryTagCopiesCleared;
            },
          ),
        ),
        if (beforeRestore > 0)
          _cacheRow(
            context,
            l.memoryBeforeRestore,
            l.memoryBeforeRestoreHint,
            beforeRestore,
            () => _confirmAndRun(
              context,
              title: l.memoryClearBeforeRestoreTitle,
              body: l.memoryClearBeforeRestoreBody,
              run: () async {
                deleteBeforeRestoreCopy((await ref.read(appDataPathsProvider.future)).database);
                container.invalidate(appDataUsageProvider);
                return l.memoryBeforeRestoreCleared;
              },
            ),
          ),
      ],
    );
  }

  Widget _rows(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    List<AppDataItem> items,
  ) {
    final rows = <({String title, String? meta, int bytes})>[
      for (final i in items)
        if (!clearableKinds.contains(i.kind) &&
            i.kind != AppDataKind.covers &&
            i.kind != AppDataKind.tagBackups &&
            i.kind != AppDataKind.beforeRestore)
          (
            title: _label(l, i.kind),
            meta: switch (i.kind) {
              AppDataKind.database => l.memoryDatabaseHint,
              AppDataKind.tagBackups => l.memoryTagBackupsHint,
              _ => null,
            },
            bytes: i.bytes,
          ),
    ]..sort((a, b) => b.bytes.compareTo(a.bytes));
    final shown = [
      for (final r in rows)
        if (r.bytes >= _minBytes) r,
    ];
    final hidden = rows.any((r) => r.bytes > 0 && r.bytes < _minBytes);
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodySmall?.copyWith(color: context.cc.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in shown)
          WeightRow(
            title: r.title,
            subtitle: r.meta,
            bytes: r.bytes,
            fraction: shareOf(r.bytes, shown.first.bytes),
          ),
        if (hidden)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.margin,
              CcDims.gap8,
              CcDims.margin,
              0,
            ),
            child: Text(l.memoryTinyNote, style: muted),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final usage = ref.watch(appDataUsageProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(l.memoryAppData),
        usage.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(CcDims.margin),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, st) {
            AppLog.w('app data sizes unavailable', e, st);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: Text(l.memoryUnavailable),
            );
          },
          data: (items) => _rows(context, ref, l, items),
        ),
        SectionHeader(l.memoryCache),
        usage.maybeWhen(
          data: (items) => _caches(context, ref, l, items),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }
}
