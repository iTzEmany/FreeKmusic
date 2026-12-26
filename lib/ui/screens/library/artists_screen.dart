import 'package:material_ui/material_ui.dart';

import '../../../data/sort_spec.dart' show ListScreen;
import 'library_list_screen.dart';

class ArtistsScreen extends StatelessWidget {
  const ArtistsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryListScreen(screen: ListScreen.artists);
}
