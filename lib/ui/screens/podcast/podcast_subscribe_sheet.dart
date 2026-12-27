import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/podcast/podcast_models.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_ops.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/show_msg.dart';
import 'podcast_texts.dart';

/// «Aggiungi per indirizzo»: the address of a feed. Search by name lives in Search › Podcast.
class PodcastSubscribeSheet extends ConsumerStatefulWidget {
  const PodcastSubscribeSheet({super.key});

  static Future<void> show(BuildContext context) => showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const PodcastSubscribeSheet(),
  );

  @override
  ConsumerState<PodcastSubscribeSheet> createState() => _PodcastSubscribeSheetState();
}

class _PodcastSubscribeSheetState extends ConsumerState<PodcastSubscribeSheet> {
  final _url = TextEditingController();
  bool _busy = false;
  PodcastErrorKind? _error;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _subscribe() async {
    final url = _url.text;
    if (_busy || url.trim().isEmpty) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final title = await ref.read(podcastOpsProvider).followUrl(url);
      if (!mounted) return;
      showMsg(context, l.podcastSubscribed(title));
      Navigator.of(context).pop();
    } on PodcastException catch (e) {
      AppLog.w('podcast subscribe failed', e);
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.kind;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        CcDims.margin,
        0,
        CcDims.margin,
        CcDims.gap16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.podcastAddByAddress, style: theme.titleMedium),
          const SizedBox(height: CcDims.gap4),
          Text(l.podcastAddHint, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
          const SizedBox(height: CcDims.gap12),
          TextField(
            key: const ValueKey('feed-url'),
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: l.podcastFeedUrl, prefixIcon: const Icon(Icons.link_rounded)),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _subscribe(),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: CcDims.gap12),
              child: LinearProgressIndicator(),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap12),
              child: Text(
                podcastErrorText(l, _error!),
                key: const ValueKey('subscribe-error'),
                style: TextStyle(color: cc.error),
              ),
            ),
          const SizedBox(height: CcDims.gap12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap8,
            children: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
              FilledButton(
                key: const ValueKey('feed-go'),
                onPressed: _busy || _url.text.trim().isEmpty ? null : _subscribe,
                child: Text(l.smartAddValue),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
