/// Which backing-track files the player holds: the one the current item plays
/// and the one the gapless window was given. Knows nothing of the handler.
class KaraokeLink {
  KaraokeLink();

  /// The backing track the current item plays, or null when it plays its own file.
  String? path;

  /// The one the gapless window was given.
  ({int id, String path})? next;

  /// Told which backing-track files are in use (playing or prepared), to keep them in the cache.
  void Function(Set<String> paths)? onInUse;

  static const Object _keep = Object();

  void set({Object? path = _keep, Object? next = _keep}) {
    if (path != _keep) this.path = path as String?;
    if (next != _keep) this.next = next as ({int id, String path})?;
    onInUse?.call({?this.path, ?this.next?.path});
  }

  /// The prepared next track became the current one: its base (if any) plays now.
  void advanced(int preparedId) =>
      set(path: next?.id == preparedId ? next?.path : null, next: null);

  /// Drops the prepared base, telling only when there was one.
  void clearNext() {
    if (next != null) set(next: null);
  }

  /// A change to [wanted] (null = the own file) reloads the current item only
  /// when something is loaded, it is not a radio and it plays something else.
  bool needsReload(String? wanted, {required bool hasCurrent, required bool isRadio}) =>
      hasCurrent && !isRadio && wanted != path;
}
