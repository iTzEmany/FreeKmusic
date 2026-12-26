import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/library_entries.dart' show LibraryKind;
import 'library_list_screen.dart';

class ArtistsScreen extends StatelessWidget {
  const ArtistsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryListScreen(kind: LibraryKind.artist);
}
