import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/podcast/apple_podcasts.dart' show PodcastGenre;
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import 'podcast_chart_grid.dart';
import 'podcast_texts.dart';

/// The chart of one category, for the country of the charts (never «Nel mondo»).
class PodcastCategoryScreen extends StatelessWidget {
  const PodcastCategoryScreen({super.key, required this.genre});

  final PodcastGenre genre;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: CcAppBar(contentWidth: PageFrame.maxWidth, title: podcastGenreName(context.l10n, genre)),
    body: PageFrame(child: PodcastChartView(genreId: genre.id)),
  );
}
