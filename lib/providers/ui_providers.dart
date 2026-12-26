import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nav_providers.dart' show SearchSection;

/// One per Search section; shared so Ctrl+F in the shell can focus the field.
final searchFocusProvider = Provider.family<FocusNode, SearchSection>((ref, section) {
  final node = FocusNode(debugLabel: 'search ${section.name}');
  ref.onDispose(node.dispose);
  return node;
});

/// The lens of the Library: the shell takes the keyboard down when a result opens.
final librarySearchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'library search');
  ref.onDispose(node.dispose);
  return node;
});

/// The text of each Search section, shared by its field and the pages that read it.
final searchControllerProvider = Provider.family<TextEditingController, SearchSection>((ref, _) {
  final c = TextEditingController();
  ref.onDispose(c.dispose);
  return c;
});

/// Counts the Ctrl+F requests for the Library's own search; `LibraryScreen` opens it.
class LibrarySearchRequestNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final librarySearchRequestProvider =
    NotifierProvider<LibrarySearchRequestNotifier, int>(
      LibrarySearchRequestNotifier.new,
    );

/// A text for a Search section to run; only `openSearchWith` writes it.
class SearchPrefillNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? text) => state = text;
}

final searchPrefillProvider =
    NotifierProvider<SearchPrefillNotifier, String?>(SearchPrefillNotifier.new);

/// The same for Search › Podcast.
final podcastPrefillProvider =
    NotifierProvider<SearchPrefillNotifier, String?>(SearchPrefillNotifier.new);

/// The same for Search › Radio.
final radioPrefillProvider =
    NotifierProvider<SearchPrefillNotifier, String?>(SearchPrefillNotifier.new);

/// Counts the «Apri» of an episode's heart outside Library; the shell opens the liked episodes.
class OpenLikedNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final openLikedEpisodesProvider = NotifierProvider<OpenLikedNotifier, int>(OpenLikedNotifier.new);

/// Counts the F5 requests: the page on screen (Search, Nuove uscite, the online
/// pages) reads again, see [listenReload].
class ReloadRequestNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final reloadRequestProvider =
    NotifierProvider<ReloadRequestNotifier, int>(ReloadRequestNotifier.new);

final _reloading = Expando<bool>('reloading');

/// Call from `build`: runs [onReload] on F5 when this page is the one shown
/// (not a page under another one, nor one of a hidden tab). A second F5 while
/// the first reload runs is dropped.
void listenReload(BuildContext context, WidgetRef ref, FutureOr<void> Function()? onReload) {
  ref.listen(reloadRequestProvider, (_, _) async {
    if (onReload == null || !context.mounted || _reloading[context] == true) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true) || !TickerMode.valuesOf(context).enabled) return;
    _reloading[context] = true;
    try {
      await onReload();
    } finally {
      _reloading[context] = false;
    }
  });
}
