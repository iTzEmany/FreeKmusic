import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/library_entries.dart' show LibraryKind;
import 'albums_screen.dart';

// shortcut: replaced by the common list screen in task 263.4.
class ArtistsScreen extends StatelessWidget {
  const ArtistsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryKindScreen(LibraryKind.artist);
}
