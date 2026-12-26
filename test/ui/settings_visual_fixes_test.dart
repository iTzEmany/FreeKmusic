// Fase 256, app against mockup B: chevrons, the icon row, the Daylist subtitle, short pages, the backup error.

import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/providers/app_icon_providers.dart';
import 'package:codecore/ui/screens/settings/about_tiles.dart';
import 'package:codecore/ui/screens/settings/backup_section.dart';
import 'package:codecore/ui/screens/settings/cleanup_tiles.dart';
import 'package:codecore/ui/screens/settings/icon_follow_tile.dart';
import 'package:codecore/ui/screens/settings/network_tiles.dart';
import 'package:codecore/ui/screens/settings/report_issue_tile.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void _view(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('rows that open a screen end with a chevron', (t) async {
    _view(t, const Size(400, 1600));
    final h = await Harness.create(t);
    await h.pump(
      t,
      const Scaffold(
        body: Column(
          children: [
            LibraryCheckTile(),
            HiddenTracksTile(),
            DevicesTile(),
            ManualConnectionTile(),
            JamRemoteTile(),
            LicensesTile(),
            ReportIssueTile(),
            MoveTile(),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(8));
    await h.dispose(t);
  });

  testWidgets('the icon row is not indented by its info button', (t) async {
    _view(t, const Size(360, 800));
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: IconFollowTile()), extraOverrides: [appIconSupportedProvider.overrideWithValue(true)]);
    final title = find.descendant(of: find.byType(IconFollowTile), matching: find.byType(Text)).first;
    expect(t.getTopLeft(title).dx, t.getTopLeft(find.byType(ListTile)).dx + 16);
    expect(t.getSize(find.byType(IconButton)).shortestSide, greaterThanOrEqualTo(48));
    await h.dispose(t);
  });

  testWidgets('a short page starts at the top', (t) async {
    _view(t, const Size(400, 2000));
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.playback, advanced: SettingsAdvanced.av2)));
    expect(t.getTopLeft(find.byType(SingleChildScrollView).last).dy, 0);
    await h.dispose(t);
  });
}
