import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/paths.dart';
import '../../../core/theme/cc_colors.dart';
import '../../../core/theme/wallpaper_theme.dart';
import '../../../providers/wallpaper_theme_providers.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/theme_providers.dart';
import '../../../providers/custom_themes_providers.dart';
import '../../../services/export/save_file.dart';
import '../../../services/theme/background_image.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import 'accent_picker.dart';
import 'theme_editor_screen.dart';
import 'theme_swatch.dart';
import '../../widgets/show_msg.dart';

/// The largest theme file taken in: a theme is a few hundred bytes.
const _maxThemeFileBytes = 256 * 1024;

void _select(WidgetRef ref, String value) =>
    ref.read(settingsProvider.notifier).update((s) => s.copyWith(theme: value));

void _edit(BuildContext context, CustomTheme t) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => ThemeEditorScreen(initial: t)),
);

Widget _gap(Widget w) => Padding(padding: const EdgeInsets.only(right: CcDims.gap12), child: w);

class ThemeChoiceTile extends ConsumerStatefulWidget {
  const ThemeChoiceTile({super.key});

  @override
  ConsumerState<ThemeChoiceTile> createState() => _ThemeChoiceTileState();
}

class _ThemeChoiceTileState extends ConsumerState<ThemeChoiceTile> {
  @override
  void initState() {
    super.initState();
    // Pictures of themes that are gone are not kept.
    WidgetsBinding.instance.addPostFrameCallback((_) => _prune());
  }

  Future<void> _prune() async {
    // Remounted under an open editor: its picture is in no saved theme yet.
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return;
    try {
      final keep = {
        for (final t in ref.read(customThemesProvider).items)
          if (t.background.imagePath case final path?) ...[
            path,
            if (t.background.blur.round() > 0) blurredVariantPath(path, t.background.blur),
          ],
      };
      await pruneBackgroundImages(await themeDir(), keep);
    } on Object catch (e, st) {
      AppLog.w('could not tidy the theme pictures', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final customs = ref.watch(customThemesProvider);
    final accent = accentFromName(s.accent);
    final activeId = customThemeIdOf(s.theme);
    final active = activeId == null ? null : customs.byId(activeId);
    final isSystem = s.theme == kSystemTheme;
    final isWallpaper = ref.watch(wallpaperSelectedProvider);
    // Watched here so the entry appears, and follows the file, while the picker is open.
    final wallpaper = ref.watch(wallpaperThemeProvider);
    return ListTile(
      title: Text(l.settingsTheme),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: CcDims.gap8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              runSpacing: CcDims.gap8,
              children: [
                _gap(ThemeSwatch(
                  key: const ValueKey('theme-system'),
                  label: l.themeSystem,
                  colors: buildPalette(AppThemeId.chiaro, accent),
                  other: buildPalette(AppThemeId.notte, accent),
                  selected: isSystem,
                  onTap: () => _select(ref, kSystemTheme),
                )),
                for (final (t, name) in [
                  (AppThemeId.notte, l.themeNotte),
                  (AppThemeId.oled, l.themeOled),
                  (AppThemeId.chiaro, l.themeChiaro),
                ])
                  _gap(ThemeSwatch(
                    label: name,
                    colors: buildPalette(t, accent),
                    glow: t == AppThemeId.notte,
                    selected: active == null && !isSystem && !isWallpaper && appThemeIdFromName(s.theme) == t,
                    onTap: () => _select(ref, t.name),
                  )),
                if (wallpaper.exists || isWallpaper)
                  _gap(ThemeSwatch(
                    key: const ValueKey('theme-wallpaper'),
                    label: l.themeWallpaper,
                    colors: wallpaper.colors ?? buildPalette(AppThemeId.notte, CcAccent.viola),
                    selected: isWallpaper,
                    onTap: () => _select(ref, kWallpaperTheme),
                  )),
                for (final t in customs.items)
                  _gap(ThemeSwatch(
                    key: ValueKey('theme-${t.id}'),
                    label: t.name,
                    colors: t.resolve(),
                    selected: active?.id == t.id,
                    onTap: () => _select(ref, customThemeSettingValue(t.id)),
                  )),
              ],
            ),
            if (isWallpaper) Text(l.themeWallpaperHint),
          ],
        ),
      ),
    );
  }
}

/// The row that starts a custom theme.
class NewThemeTile extends ConsumerWidget {
  const NewThemeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    key: const ValueKey('theme-new'),
    title: Text(context.l10n.themeNew),
    onTap: () => _new(context, ref),
  );
}

/// A new theme starts as a copy of what is in use.
void _new(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.read(settingsProvider);
  final platform = ref.read(platformBrightnessProvider);
  final customs = ref.read(customThemesProvider);
  if (customs.items.length >= kMaxCustomThemes) {
    showMsg(context, l.themeLimit);
    return;
  }
  final id = ref.read(customThemesProvider.notifier).newId();
  final name = '${l.themeEditorTitle} ${customs.items.length + 1}';
  final current = customThemeIdOf(s.theme) == null ? null : customs.byId(customThemeIdOf(s.theme)!);
  final start = current != null
      ? current.withId(id).copyWith(name: name)
      : CustomTheme(
          id: id,
          name: name,
          base: resolveThemeId(s.theme, platform),
          overrides: accentFromName(s.accent) == CcAccent.viola
              ? const {}
              : {CcToken.accent: buildPalette(resolveThemeId(s.theme, platform), accentFromName(s.accent)).accent},
        );
  _edit(context, start);
}

void _duplicate(BuildContext context, WidgetRef ref, CustomTheme t) {
  final l = context.l10n;
  final n = ref.read(customThemesProvider.notifier);
  final copy = t.withId(n.newId()).copyWith(name: l.themeCopyName(t.name));
  if (!n.put(copy)) return showMsg(context, l.themeLimit);
  _select(ref, customThemeSettingValue(copy.id));
}

Future<void> _export(CustomTheme t) async {
  final slug = t.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  final bytes = Uint8List.fromList(utf8.encode(t.forExport().encode()));
  try {
    await saveBytes('${slug.isEmpty ? 'tema' : slug}.codecore-theme.json', bytes, mimeType: 'application/json');
  } on Object catch (e, st) {
    AppLog.w('could not export the theme', e, st);
  }
}

Future<void> _import(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final res = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json']);
  final path = res.isEmpty ? null : res.first.path;
  if (path == null) return;
  CustomTheme? t;
  try {
    final f = File(path);
    if (await f.length() <= _maxThemeFileBytes) t = CustomTheme.decode(await f.readAsString());
  } on Object catch (e, st) {
    AppLog.w('could not read the theme file', e, st);
  }
  if (!context.mounted) return;
  if (t == null) return showMsg(context, l.themeImportFailed);
  final n = ref.read(customThemesProvider.notifier);
  // Another id (the file may come from this very device), and no picture.
  final imported = t.forExport().withId(n.newId());
  if (!n.put(imported)) return showMsg(context, l.themeLimit);
  _select(ref, customThemeSettingValue(imported.id));
  // No cover or picture to pass: cover colours are limited, and an import has no picture.
  showMsg(context, hasLowContrastText(imported.resolve(), background: imported.background)
      ? '${l.themeImported} ${l.themeLowContrastWarning}'
      : l.themeImported);
}

void _delete(BuildContext context, WidgetRef ref, CustomTheme t) {
  final l = context.l10n;
  final wasActive = ref.read(settingsProvider).theme == customThemeSettingValue(t.id);
  ref.read(customThemesProvider.notifier).remove(t.id);
  showUndoSnack(context, l.themeDeleted, () {
    ref.read(customThemesProvider.notifier).put(t);
    if (wasActive) _select(ref, customThemeSettingValue(t.id));
  });
}

/// Edit, duplicate, export, delete: only while a custom theme is in use.
class ThemeActionsTile extends ConsumerWidget {
  const ThemeActionsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final activeId = customThemeIdOf(ref.watch(settingsProvider.select((s) => s.theme)));
    final customs = ref.watch(customThemesProvider);
    final active = activeId == null ? null : customs.byId(activeId);
    if (active == null) return const SizedBox.shrink();
    return ListTile(
      title: Text(active.name),
      subtitle: Wrap(
        spacing: CcDims.gap4,
        children: [
          TextButton.icon(
            key: const ValueKey('theme-edit'),
            onPressed: () => _edit(context, active),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(l.themeEdit),
          ),
          TextButton.icon(
            key: const ValueKey('theme-duplicate'),
            onPressed: () => _duplicate(context, ref, active),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(l.themeDuplicate),
          ),
          TextButton.icon(
            key: const ValueKey('theme-export'),
            onPressed: () => _export(active),
            icon: const Icon(Icons.file_upload_outlined, size: 18),
            label: Text(l.themeExport),
          ),
          TextButton.icon(
            key: const ValueKey('theme-delete'),
            onPressed: () => _delete(context, ref, active),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(l.themeDelete),
          ),
        ],
      ),
    );
  }
}

class ThemeImportTile extends ConsumerWidget {
  const ThemeImportTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    key: const ValueKey('theme-import'),
    title: Text(context.l10n.themeImport),
    onTap: () => _import(context, ref),
  );
}

/// The accent colours; a custom theme carries its own.
class AccentTile extends ConsumerWidget {
  const AccentTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider.select((c) => (theme: c.theme, accent: c.accent)));
    final activeId = customThemeIdOf(s.theme);
    // Those themes bring their own accent.
    if (ref.watch(wallpaperSelectedProvider) || activeId != null && ref.watch(customThemesProvider).byId(activeId) != null) {
      return const SizedBox.shrink();
    }
    final platform = ref.watch(platformBrightnessProvider);
    return ListTile(
      title: Text(context.l10n.settingsAccent),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: CcDims.gap12),
        child: AccentPicker(
          theme: resolveThemeId(s.theme, platform),
          selected: accentFromName(s.accent),
          onSelected: (a) =>
              ref.read(settingsProvider.notifier).update((c) => c.copyWith(accent: a.name)),
        ),
      ),
    );
  }
}
