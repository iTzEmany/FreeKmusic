part of 'activity_log_screen.dart';

/// «N correzioni da confermare»: the way to the proposals. Not a line of the Registro.
class LogPendingBox extends ConsumerWidget {
  const LogPendingBox({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(proposalsProvider.select((p) => p.value?.length ?? 0));
    if (count == 0) return const SizedBox.shrink();
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final title = l.recogToConfirm(count);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border.all(color: cc.accent), borderRadius: BorderRadius.circular(CcDims.rCard)),
        child: CcTile(
          key: const ValueKey('to-confirm'),
          semanticsLabel: '$title. ${l.logPendingSub}',
          onTap: () => ShellNav.open<void>(context, const ProposalsScreen()),
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap12),
            child: Row(
              children: [
                Icon(Icons.rule_rounded, color: cc.accentSoft),
                const SizedBox(width: CcDims.gap12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.titleSmall),
                      Text(l.logPendingSub, style: theme.bodyMedium?.copyWith(color: cc.textMuted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: cc.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «1 importazione da finire, apri Attività», only while there are unfinished ones.
class LogImportsLink extends ConsumerWidget {
  const LogImportsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unfinishedImportsProvider.select((v) => groupImportChains(v.value ?? const []).length));
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const ValueKey('log-imports'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: const Icon(Icons.schedule_rounded),
          label: Text(context.l10n.logImportsRunning(count)),
          onPressed: () => ActivitySheet.show(context),
        ),
      ),
    );
  }
}
