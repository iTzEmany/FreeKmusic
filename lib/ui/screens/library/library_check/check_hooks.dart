import 'package:material_ui/material_ui.dart';

import '../../../../data/db/app_database.dart';

/// What the section widgets need from heavier screens, handed in by [LibraryCheckScreen] so they do not
/// import them back (import cycle ratchet).
class CheckHooks extends InheritedWidget {
  const CheckHooks({super.key, required this.preview, required super.child});

  final Future<void> Function(BuildContext context, Track track) preview;

  static CheckHooks of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CheckHooks>()!;

  @override
  bool updateShouldNotify(CheckHooks old) => false;
}
