import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/custom_themes_providers.dart';
import '../../../services/theme/background_image.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../../core/theme/cc_colors.dart';
import '../../widgets/color_picker.dart';
import '../../widgets/confirm.dart';
import 'theme_background_editor.dart';
import 'theme_labels.dart';
import 'theme_preview.dart';
import '../../widgets/segmented_blocks.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';

/// The tokens a simple theme asks for; the rest follow from them.
const _simpleTokens = [CcToken.bg, CcToken.accent, CcToken.text];

/// One pair of colours that has to be readable together.
class ContrastCheck {
  const ContrastCheck(this.label, this.fg, this.bg, this.min, this.fix);

  final String label;
  final Color fg, bg;
  final double min;

  /// The token to move so the pair reads, and the value it should take.
  final (CcToken, Color) Function() fix;

  double get ratio => contrastRatio(fg, bg);
  bool get ok => ratio >= min;
}

List<ContrastCheck> contrastChecks(AppLocalizations l, CcColors c) => [
  ContrastCheck(
    l.contrastTextBg,
    c.text,
    c.bg,
    4.5,
    () => (CcToken.text, ensureContrast(c.text, c.bg)),
  ),
  ContrastCheck(
    l.contrastMutedSurface,
    c.textMuted,
    Color.alphaBlend(c.surface1, c.bg),
    4.5,
    () => (
      CcToken.textMuted,
      ensureContrast(c.textMuted, Color.alphaBlend(c.surface1, c.bg)),
    ),
  ),
  ContrastCheck(
    l.contrastOnAccent,
    c.onAccent,
    c.accent,
    4.5,
    () => (CcToken.onAccent, ensureContrast(c.onAccent, c.accent)),
  ),
  ContrastCheck(
    l.contrastAccentBg,
    c.accent,
    c.bg,
    3,
    () => (CcToken.accent, ensureContrast(c.accent, c.bg, min: 3)),
  ),
  // `danger` follows isLight, so only a surface that fights it (a dark-red one) fails: the surface moves.
  ContrastCheck(
    l.contrastDangerSurface,
    c.danger,
    Color.alphaBlend(c.surface1, c.bg),
    4.5,
    () => (
      CcToken.surface1,
      ensureContrast(Color.alphaBlend(c.surface1, c.bg), c.danger),
    ),
  ),
];

/// Makes or changes one of the user's themes. Nothing is applied until «Salva».
class ThemeEditorScreen extends ConsumerStatefulWidget {
  const ThemeEditorScreen({super.key, required this.initial, this.pickImage, this.imageDir});

  final CustomTheme initial;

  /// See [ThemeBackgroundEditor]; only tests give them.
  final Future<File?> Function()? pickImage;
  final Future<Directory> Function()? imageDir;

  @override
  ConsumerState<ThemeEditorScreen> createState() => _ThemeEditorScreenState();
}

class _ThemeEditorScreenState extends ConsumerState<ThemeEditorScreen> {
  late CustomTheme _t = widget.initial;
  late final _name = TextEditingController(text: widget.initial.name);
  bool _advanced = false;
  bool _saved = false;
  CcToken? _open;
  final _recent = <Color>[];
  // Every picture this edit has seen: those no saved theme uses go when it closes.
  late final _pictures = <String>{?widget.initial.background.imagePath};

  bool get _dirty => _t.copyWith(name: _name.text.trim()) != widget.initial;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(CustomTheme next) => setState(() {
    _t = next;
    _pictures.addAll([?next.background.imagePath]);
  });

  void _tidyPictures() {
    if (_pictures.isEmpty) return;
    final used = {for (final t in ref.read(customThemesProvider).items) t.background.imagePath};
    fireAndLog(deleteBackgroundPictures(_pictures.difference(used)), 'tidy theme pictures');
  }

  void _pick(CcToken token, Color c) => _set(_t.withColor(token, c));

  /// The colour of the row being closed becomes one of the «recent» ones (not
  /// every step of a drag or of typing a code).
  void _commitOpen() {
    final t = _open;
    final c = t == null ? null : _t.overrides[t];
    if (c == null) return;
    _recent
      ..remove(c)
      ..insert(0, c);
    if (_recent.length > 8) _recent.removeLast();
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final l = context.l10n;
    return showConfirm(
      context,
      title: l.themeDiscardTitle,
      body: l.themeDiscardBody,
      confirmLabel: l.themeDiscard,
      destructive: true,
    );
  }

  void _save() {
    final l = context.l10n;
    _commitOpen();
    final name = _name.text.trim();
    final theme = _t.copyWith(name: name.isEmpty ? l.themeEditorTitle : name);
    final ok = ref.read(customThemesProvider.notifier).put(theme);
    if (!ok) {
      showMsg(context, l.themeLimit);
      return;
    }
    _saved = true;
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(theme: customThemeSettingValue(theme.id)));
    showMsg(context, l.themeSaved);
    Navigator.of(context).pop();
  }

  String? _tokenNote(AppLocalizations l, CcToken t, CcColors colors) {
    if (!_t.background.isColored) return null;
    if (t == CcToken.textFaint) return l.themeFaintAsMuted;
    final own = _t.overrides[t];
    return own != null && own != tokenColor(colors, t) ? l.themeColorAdapted : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = _t.resolve();
    final tokens = _advanced ? CcToken.values : _simpleTokens;
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: _saved || !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return _tidyPictures();
        final nav = Navigator.of(context);
        if (await _confirmDiscard()) nav.pop();
      },
      child: Scaffold(
        appBar: CcAppBar(
          contentWidth: 760,
          compactTitle: true,
          title: l.themeEditorTitle,
          actions: [
            TextButton(onPressed: _save, child: Text(l.themeSave)),
            const SizedBox(width: CcDims.gap8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                CcDims.margin,
                CcDims.gap8,
                CcDims.margin,
                CcDims.gap32,
              ).withDock(context),
              children: [
                TextField(
                  controller: _name,
                  maxLength: 40,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.themeName),
                ),
                const SizedBox(height: CcDims.gap8),
                Text(l.themeBase, style: text.titleSmall),
                const SizedBox(height: CcDims.gap8),
                SegmentedBlocks<AppThemeId>(
                  radius: CcDims.rCard,
                  idleWeight: FontWeight.w700,
                  items: [
                    BlockItem(
                      value: AppThemeId.notte,
                      icon: Icons.dark_mode_outlined,
                      label: l.themeNotte,
                    ),
                    BlockItem(
                      value: AppThemeId.oled,
                      icon: Icons.contrast,
                      label: l.themeOled,
                    ),
                    BlockItem(
                      value: AppThemeId.chiaro,
                      icon: Icons.light_mode_outlined,
                      label: l.themeChiaro,
                    ),
                  ],
                  selected: _t.base,
                  onChanged: (v) => _set(_t.copyWith(base: v)),
                ),
                const SizedBox(height: CcDims.gap16),
                SegmentedBlocks<bool>(
                  radius: CcDims.rCard,
                  idleWeight: FontWeight.w700,
                  items: [
                    BlockItem(
                      value: false,
                      icon: Icons.palette_outlined,
                      label: l.themeModeSimple,
                    ),
                    BlockItem(
                      value: true,
                      icon: Icons.tune,
                      label: l.themeModeAdvanced,
                    ),
                  ],
                  selected: _advanced,
                  onChanged: (v) => setState(() {
                    _commitOpen();
                    _advanced = v;
                    _open = null;
                  }),
                ),
                const SizedBox(height: CcDims.gap16),
                Text(l.themePreview, style: text.titleSmall),
                const SizedBox(height: CcDims.gap8),
                ThemePreview(colors: colors, background: _t.background),
                const SizedBox(height: CcDims.gap16),
                ThemeBackgroundEditor(
                  themeId: _t.id,
                  colors: colors,
                  background: _t.background,
                  recent: _recent,
                  pickImage: widget.pickImage,
                  imageDir: widget.imageDir,
                  onChanged: (b) => _set(_t.copyWith(background: b)),
                ),
                const SizedBox(height: CcDims.gap16),
                for (final t in tokens)
                  _TokenRow(
                    key: ValueKey('token-${t.name}'),
                    label: tokenLabel(l, t),
                    // The user's own value: resolve() may adapt it on colour backgrounds.
                    color: _t.overrides[t] ?? tokenColor(colors, t),
                    note: _tokenNote(l, t, colors),
                    set: _t.overrides.containsKey(t),
                    open: _open == t,
                    allowAlpha: hasAlphaToken(t),
                    recent: _recent,
                    onToggle: () => setState(() {
                      _commitOpen();
                      _open = _open == t ? null : t;
                    }),
                    onChanged: (c) => _pick(t, c),
                    onReset: () => _set(_t.withoutColor(t)),
                  ),
                const SizedBox(height: CcDims.gap16),
                _ContrastSection(
                  colors: colors,
                  onFix: (token, color) => _set(_t.withColor(token, color)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContrastSection extends StatelessWidget {
  const _ContrastSection({required this.colors, required this.onFix});

  final CcColors colors;
  final void Function(CcToken token, Color color) onFix;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final checks = contrastChecks(l, colors);
    return DecoratedBox(
      decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
      child: Padding(
        padding: const EdgeInsets.all(CcDims.gap12),
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.themeContrastTitle, style: text.titleSmall),
        for (final c in checks)
          ListTile(
            key: ValueKey('contrast-${c.label}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              c.ok
                  ? Icons.check_circle_outline_rounded
                  : Icons.warning_amber_rounded,
              color: c.ok ? cc.accentSoft : cc.error,
            ),
            title: Text(c.label),
            subtitle: Text(
              '${c.ratio.toStringAsFixed(1)}:1, ${c.ok ? l.themeContrastOk : l.themeContrastLow}',
            ),
            trailing: c.ok
                ? null
                : TextButton(
                    onPressed: () {
                      final (token, color) = c.fix();
                      onFix(token, color);
                    },
                    child: Text(l.themeFix),
                  ),
          ),
      ],
    ),
      ),
    );
  }
}

/// A colour of the theme: its swatch and code; a tap opens the picker below.
class _TokenRow extends StatelessWidget {
  const _TokenRow({
    super.key,
    required this.label,
    required this.color,
    this.note,
    required this.set,
    required this.open,
    required this.allowAlpha,
    required this.recent,
    required this.onToggle,
    required this.onChanged,
    required this.onReset,
  });

  final String label;
  final Color color;
  final String? note;
  final bool set, open, allowAlpha;
  final List<Color> recent;
  final VoidCallback onToggle, onReset;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onToggle,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: cc.textFaint),
            ),
          ),
          title: Text(label),
          subtitle: Text(note == null ? colorToHex(color) : '${colorToHex(color)}, $note'),
          trailing: set
              ? IconButton(
                  tooltip: l.themeResetColor,
                  icon: const Icon(Icons.restart_alt_rounded),
                  onPressed: onReset,
                )
              : Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                ),
        ),
        // Instant open/close: no per-row layout animation.
        if (open)
          Padding(
            padding: const EdgeInsets.only(bottom: CcDims.gap12),
            child: CcColorPicker(
              color: color,
              allowAlpha: allowAlpha,
              onChanged: onChanged,
              recent: recent,
              labels: pickerLabels(l),
            ),
          ),
      ],
    );
  }
}
