import 'package:material_ui/material_ui.dart';

import '../../../data/sort_spec.dart' show ListScreen;
import 'library_list_screen.dart';

class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryListScreen(screen: ListScreen.albums);
}
