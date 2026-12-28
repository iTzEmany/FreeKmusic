import 'package:codecore/ui/screens/home/resume_carousel.dart';
import 'package:flutter_test/flutter_test.dart';

/// The «Riprendi» item in the place [name] («resume-album», «resume-track-1»).
Finder resumeCard(String name) =>
    find.byWidgetPredicate((w) => w is ResumeCard && w.slot.key == name);
