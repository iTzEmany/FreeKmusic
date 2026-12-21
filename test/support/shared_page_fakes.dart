import 'dart:async';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/services/issue/link_opener.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_ytm.dart';

/// Looks a watch address up by its id; [held] keeps every answer back until [release], [gone] ids are not found,
/// [failAll] makes every request throw it and [failIds] the ones of those ids (a dead network, a missing yt-dlp, a
/// timeout). Counts how many requests ran at once.
class SharedYt implements YoutubeService {
  final asked = <String>[];
  final gone = <String>{};
  Object? failAll;
  final failIds = <String, Object>{};
  Completer<void>? held;
  int active = 0, maxActive = 0;

  void hold() => held = Completer<void>();
  void release() {
    held?.complete();
    held = null;
  }

  @override
  Future<List<YtResult>> search(String query) async {
    asked.add(query);
    active++;
    if (active > maxActive) maxActive = active;
    try {
      await held?.future;
      final id = query.substring(query.length - 11);
      final fail = failIds[id] ?? failAll;
      if (fail != null) throw fail;
      if (gone.contains(id)) return [];
      return [ytmSong(id, 'Found $id', artist: 'Found artist', seconds: 200)];
    } finally {
      active--;
    }
  }

  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) => search(query);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeNet extends NetworkProbe {
  FakeNet(this.online) : super(android: false);
  bool online;
  @override
  Future<NetworkKind> current() async => NetworkKind(online: online);
}

/// Records what the player was asked to play.
class SharedCtrl implements PlayerController {
  final mixed = <List<String>>[];
  final played = <String>[];
  final enqueued = <String>[];
  @override
  bool inJam = false;
  @override
  bool jamQueueFull = false;
  @override
  bool isPlayingList(Object key) => mixed.isNotEmpty;
  @override
  Future<void> playMixed(List<MixItem> items, {int? index, PlayContext? context, bool? shuffle, Object? listKey}) async =>
      mixed.add([for (final i in items) i.online!.id]);
  @override
  Future<bool?> playFromSearch({dynamic track, YtResult? online}) async {
    played.add(online!.id);
    return true;
  }

  @override
  Future<void> appendOnline(YtResult r) async => enqueued.add(r.id);
  @override
  Future<void> enqueueOnline(YtResult r) async => enqueued.add(r.id);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeOpener extends LinkOpener {
  final urls = <String>[];
  @override
  Future<bool> open(String url) async {
    urls.add(url);
    return true;
  }
}

/// Every button and tappable row of the page is at least 48 dp tall.
void expectTargets48(WidgetTester t) {
  for (final b in t.widgetList(find.byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton))) {
    final size = t.getSize(find.byWidget(b));
    expect(size.height, greaterThanOrEqualTo(48), reason: '${b.runtimeType} is ${size.height} high');
  }
}
