import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings/list_sorts.dart';
import '../data/sort_spec.dart';
import 'settings_providers.dart';

/// The order of one screen: reading never writes, [ListSortNotifier.set] saves the choice.
final listSortProvider = NotifierProvider.family<ListSortNotifier, SortSpec, ListScreen>(ListSortNotifier.new);

class ListSortNotifier extends Notifier<SortSpec> {
  ListSortNotifier(this.screen);

  final ListScreen screen;

  @override
  SortSpec build() => ref.watch(settingsProvider.select((s) => listSortOf(s, screen)));

  void set(SortSpec spec) => ref.read(settingsProvider.notifier).update((s) => withListSort(s, screen, spec));
}
