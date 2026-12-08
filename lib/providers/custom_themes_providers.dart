import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/fire_and_log.dart';
import '../core/theme/custom_theme.dart';
import '../core/theme/palette.dart';
import '../core/uuid.dart';
import 'settings_providers.dart';
import 'settings_save.dart';

/// The themes the user made, saved on every change.
class CustomThemesNotifier extends Notifier<CustomThemes> {
  @override
  CustomThemes build() =>
      CustomThemes.decode(ref.read(settingsStoreProvider).readCustomThemesRaw());

  void _set(CustomThemes next) {
    state = next;
    fireAndLog(persistOrWarn(ref, () => ref.read(settingsStoreProvider).writeCustomThemesRaw(next.encode()), 'the themes'), 'save themes');
  }

  /// A new theme id (not used by any of the existing ones).
  String newId() {
    var id = newUuid();
    while (state.byId(id) != null) {
      id = newUuid();
    }
    return id;
  }

  /// Saves [theme] (a new one, or a changed one with the same id). False when
  /// it is new and the list is full.
  bool put(CustomTheme theme) {
    final next = state.put(theme);
    if (identical(next, state)) return false;
    _set(next);
    return true;
  }

  /// Deletes a theme; if it was the one in use the app goes back to Notte.
  void remove(String id) {
    _set(state.remove(id));
    final current = ref.read(settingsProvider).theme;
    if (customThemeIdOf(current) == id) {
      ref.read(settingsProvider.notifier).update((s) => s.copyWith(theme: AppThemeId.notte.name));
    }
  }
}

final customThemesProvider =
    NotifierProvider<CustomThemesNotifier, CustomThemes>(CustomThemesNotifier.new);
