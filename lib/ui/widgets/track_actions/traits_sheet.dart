import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/traits_providers.dart';
import '../../screens/daylist/daylist_labels.dart' show daylistDotted, daylistLevelName;
import '../../theme/tokens.dart';
import '../cc_sheet.dart';

/// «Correggi ritmo, voce e lingua» (R-434, R-435) of one song or of a selection (songs only, the caller
/// filters). Only what the user touches is written. True when something was written.
Future<bool> showTraitsSheet(BuildContext context, List<Track> tracks) async {
  if (tracks.isEmpty || !context.mounted) return false;
  // With several songs: the fields on which they differ.
  var differ = const <String>{};
  if (tracks.length > 1) {
    try {
      final all = await ProviderScope.containerOf(context, listen: false).read(traitsOpsProvider).sounds();
      final picked = [for (final t in tracks) all[t.id]];
      bool differs(Object? Function(int i) of) => {for (var i = 0; i < picked.length; i++) of(i)}.length > 1;
      differ = {
        if (differs((i) => picked[i]?.bpm)) 'bpm',
        if (differs((i) => picked[i]?.level)) 'level',
        if (differs((i) => picked[i]?.sung)) 'voice',
        if (differs((i) => picked[i]?.langs.join(','))) 'lang',
      };
    } on Object catch (e, st) {
      // The sheet still opens: only the touched fields are written.
      AppLog.w('traits of the songs not read', e, st);
    }
    if (!context.mounted) return false;
  }
  final locale = context.l10n.localeName;
  return await showCcSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _TraitsSheet(tracks: tracks, differ: differ, locale: locale),
      ) ??
      false;
}

class _TraitsSheet extends ConsumerStatefulWidget {
  const _TraitsSheet({required this.tracks, required this.differ, required this.locale});

  final List<Track> tracks;
  final Set<String> differ;
  final String locale;

  @override
  ConsumerState<_TraitsSheet> createState() => _TraitsSheetState();
}

class _TraitsSheetState extends ConsumerState<_TraitsSheet> {
  /// The effective values of the one song, followed while the sheet is open.
  TrackTraits _was = const TrackTraits();
  late final bool _single = widget.tracks.length == 1;
  final _bpm = TextEditingController();

  // The touched fields, as in [ManualEdit]: null = untouched, a record holding null = back to automatic.
  bool _bpmTouched = false, _bpmAuto = false;
  (int?,)? _level;
  (bool?,)? _sung;
  (String?, String?)? _langs;

  bool _bpmInvalid = false, _failed = false, _busy = false;

  String _bpmText(double v) => NumberFormat('0.##########', widget.locale).format(v);

  /// A hand tempo as saved; a measured or Deezer one rounded, as it is read elsewhere.
  String? _shownBpm(TrackTraits t) =>
      t.bpm == null ? null : _bpmText(t.bpmSource == TraitSource.manual ? t.bpm! : t.bpm!.roundToDouble());

  /// Emptying the field: automatic for one song, «don't change» for several.
  bool get _emptied => _bpmTouched && _bpm.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    if (!_single) return;
    ref.listenManual(trackTraitsProvider(widget.tracks.single.id), (_, next) {
      if (next.hasError) AppLog.w('traits of a song not read', next.error, next.stackTrace);
      final value = next.value;
      if (value == null) return;
      setState(() {
        _was = value;
        if (!_bpmTouched && !_bpmAuto) _bpm.text = _shownBpm(value) ?? '';
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _bpm.dispose();
    super.dispose();
  }

  double? get _typed {
    final v = double.tryParse(_bpm.text.trim().replaceAll(',', '.'));
    return v != null && v.isFinite ? v : null;
  }

  void _scale(double factor) {
    final v = _typed;
    if (v == null) return;
    setState(() {
      _bpm.text = _bpmText(v * factor);
      _bpmTouched = true;
      _bpmAuto = false;
      _bpmInvalid = false;
    });
  }

  List<String> get _shownLangs => _langs != null ? [?_langs!.$1, ?_langs!.$2] : (_single ? _was.langs : const []);

  void _toggleLang(String code) {
    final next = [..._shownLangs];
    if (!next.remove(code)) next.add(code);
    setState(() {
      // With several songs, nothing picked is «don't change», not «back to automatic».
      _langs = next.isEmpty && !_single ? null : (next.firstOrNull, next.length > 1 ? next[1] : null);
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    (double?,)? bpm;
    if (_bpmAuto || (_single && _emptied)) {
      bpm = (null,);
    } else if (_bpmTouched && !_emptied) {
      final v = _typed;
      if (v == null || checkManual(bpm: v, updatedAt: 1) == null) {
        setState(() => _bpmInvalid = true);
        return;
      }
      bpm = (v,);
    }
    final navigator = Navigator.of(context);
    if (bpm == null && _level == null && _sung == null && _langs == null) return navigator.pop(false);
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(traitsOpsProvider)
          .edit([for (final t in widget.tracks) t.id], (bpm: bpm, level: _level, sung: _sung, langs: _langs));
    } on Object catch (e, st) {
      AppLog.w('hand correction not written', e, st);
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
      return;
    }
    // Cancel or back during the write already closed it: a second pop would take the page under.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) navigator.pop(true);
  }

  /// The right side of a field head: where the shown value comes from, or what will happen to it.
  String _status(String field, {required bool touched, required bool auto, String? value, TraitSource? source}) {
    final l = context.l10n;
    if (auto) return l.traitsAutomatic;
    if (!_single) {
      if (touched) return l.tracksCount(widget.tracks.length);
      return widget.differ.contains(field) ? l.traitsDiffer : l.traitsKeep;
    }
    if (touched) return l.traitSource(TraitSource.manual.name);
    if (source == null) return l.traitsUnknown;
    return daylistDotted([?value, l.traitSource(source.name)]);
  }

  Widget _head(String label, String status) => Padding(
    padding: const EdgeInsets.only(top: CcDims.gap12, bottom: CcDims.gap8),
    child: MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: CcDims.gap12,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          Text(status, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
        ],
      ),
    ),
  );

  Widget _chip(String key, String label, bool selected, VoidCallback? onTap) => FilterChip(
    key: ValueKey(key),
    label: Text(label),
    selected: selected,
    onSelected: onTap == null ? null : (_) => onTap(),
  );

  /// Only for one song (mockup 2b). [field] names the button to a screen reader.
  Widget _backToAuto(String key, String field, VoidCallback reset) {
    if (!_single) return const SizedBox.shrink();
    final label = context.l10n.traitsBackToAuto;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: ValueKey('traits-auto-$key'),
        style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48))),
        onPressed: () => setState(reset),
        child: Text(label, semanticsLabel: '$label, $field'),
      ),
    );
  }

  Widget _round(String key, String text, String tooltip, double factor) => IconButton.filledTonal(
    key: ValueKey(key),
    tooltip: tooltip,
    constraints: const BoxConstraints(minWidth: CcDims.gap48, minHeight: CcDims.gap48),
    onPressed: _typed == null ? null : () => _scale(factor),
    icon: Text(text, textScaler: TextScaler.noScaling, style: Theme.of(context).textTheme.titleSmall),
  );

  List<Widget> _tempo() {
    final l = context.l10n;
    return [
      _head(
        l.traitsBpmField,
        _status('bpm',
            touched: _bpmTouched && !_emptied,
            auto: _bpmAuto || (_single && _emptied),
            value: _shownBpm(_was),
            source: _was.bpmSource),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('traits-bpm'),
              controller: _bpm,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                // The head above is the visible label.
                hintText: _single ? null : l.traitsKeep,
                errorText: _bpmInvalid ? l.traitsBpmError : null,
                errorMaxLines: 3,
              ),
              onChanged: (_) => setState(() {
                _bpmTouched = true;
                _bpmAuto = false;
                _bpmInvalid = false;
              }),
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(width: CcDims.gap8),
          _round('traits-double', '\u00D72', l.traitsDouble, 2),
          const SizedBox(width: CcDims.gap8),
          _round('traits-halve', '\u00F72', l.traitsHalve, 0.5),
        ],
      ),
      _backToAuto('bpm', l.traitsBpmField, () {
        _bpm.clear();
        _bpmAuto = true;
        _bpmTouched = false;
        _bpmInvalid = false;
      }),
    ];
  }

  List<Widget> _choices() {
    final l = context.l10n;
    Widget chips(List<Widget> children) => Wrap(spacing: CcDims.gap8, children: children);
    final level = _level != null ? _level!.$1 : (_single ? _was.level : null);
    final sung = _sung != null ? _sung!.$1 : (_single ? _was.sung : null);
    final langs = _shownLangs;
    return [
      _head(l.traitIntensity, _status('level', touched: _level != null, auto: _level == (null,), source: _was.levelSource)),
      chips([
        for (var i = 0; i < 3; i++)
          _chip('traits-level-$i', daylistLevelName(l, i), level == i, () {
            // A tap on the value shown changes nothing for one song; with several it takes the choice back.
            if (level == i && _single && _level == null) return;
            setState(() => _level = level == i && !_single ? null : (i,));
          }),
      ]),
      _backToAuto('level', l.traitIntensity, () => _level = (null,)),
      _head(l.traitVoice, _status('voice', touched: _sung != null, auto: _sung == (null,), source: _was.voiceSource)),
      chips([
        for (final (value, label) in [(true, l.traitSung), (false, l.traitInstrumental)])
          _chip('traits-voice-$value', label, sung == value, () {
            if (sung == value && _single && _sung == null) return;
            setState(() => _sung = sung == value && !_single ? null : (value,));
          }),
      ]),
      _backToAuto('voice', l.traitVoice, () => _sung = (null,)),
      _head(
        l.traitsLangTwo,
        _status('lang', touched: _langs != null, auto: _langs == (null, null), source: _was.langsSource),
      ),
      chips([
        for (final code in kSongLanguages)
          _chip('traits-lang-$code', l.traitLanguageName(code), langs.contains(code),
              langs.length >= 2 && !langs.contains(code) ? null : () => _toggleLang(code)),
      ]),
      _backToAuto('lang', l.traitLanguage, () => _langs = (null, null)),
    ];
  }

  Widget _buttons() {
    final l = context.l10n;
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.all(CcDims.gap16),
      child: OverflowBar(
        alignment: MainAxisAlignment.end,
        spacing: CcDims.gap8,
        overflowSpacing: CcDims.gap8,
        overflowAlignment: OverflowBarAlignment.end,
        children: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cc.surface2, foregroundColor: cc.text),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const ValueKey('traits-save'),
            onPressed: _busy ? null : _save,
            child: Text(_single ? l.save : l.traitsSaveMany(widget.tracks.length)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final track = widget.tracks.first;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      // Above the keyboard.
      padding: EdgeInsets.only(bottom: inset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: (MediaQuery.sizeOf(context).height - inset) * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap4, CcDims.gap16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(header: true, child: Text(l.traitsEditTitle, style: theme.titleMedium)),
                      Text(
                        _single ? daylistDotted([track.title, ?track.artist]) : l.traitsSongs(widget.tracks.length),
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                      ..._tempo(),
                      ..._choices(),
                    ],
                  ),
                ),
              ),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(l.traitsSaveFailed, style: theme.bodyMedium?.copyWith(color: cc.danger)),
                  ),
                ),
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }
}
