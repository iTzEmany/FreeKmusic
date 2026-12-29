// Real font: the widths decide where «Associa» goes, so no word may be broken.
import 'dart:io';

import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/devices/peer_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _near = Peer(id: 'g', name: 'Telefono di Giulia', host: '10.0.0.4', port: 1, tlsPort: 2, platform: 'android');

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(active: true, peers: [_near]);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Figtree')
      ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Figtree-Variable.ttf').readAsBytesSync())));
    await font.load();
  });

  for (final lang in ['pt', 'es', 'de', 'it', 'fr']) {
    for (final width in [320.0, 360.0]) {
      testWidgets('$lang, $width dp, 200 %: no word of the nearby card is broken', (t) async {
        t.view.physicalSize = Size(width, 1400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final h = await Harness.create(t);
        await h.pump(t, const Scaffold(body: DevicesSheet()),
            locale: Locale(lang), textScale: 2, extraOverrides: [shareHubProvider.overrideWith(_Hub.new)]);
        final card = find.byType(PeerCard);
        await t.scrollUntilVisible(card, 100, scrollable: find.byType(Scrollable).first);
        final texts = find.descendant(of: card, matching: find.byType(RichText)).evaluate().toList();
        for (final e in texts) {
          final p = e.renderObject! as RenderParagraph;
          expect(p.size.width + 0.5, greaterThanOrEqualTo(p.getMinIntrinsicWidth(double.infinity).floorToDouble()),
              reason: p.text.toPlainText());
        }
        expect(t.takeException(), isNull);
        await h.dispose(t);
      });
    }
  }
}
