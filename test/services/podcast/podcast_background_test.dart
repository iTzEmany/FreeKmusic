import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/podcast/podcast_background.dart';
import 'package:codecore/services/podcast/podcast_models.dart';
import 'package:codecore/services/podcast/podcast_service.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test; fakeAsync is the spec's clock (187.1)
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsStore store;
  late NetworkKind net;
  late List<Duration> rounds;
  late List<Future<bool> Function()> proceeds;
  late DateTime now;
  late List<int> told;
  late Object Function() answer;

  PodcastBackgroundController build() => PodcastBackgroundController(
    store: store,
    network: () async => net,
    refresh: (staleFor, proceed) async {
      proceeds.add(proceed);
      rounds.add(staleFor);
      final a = answer();
      if (a is Exception) throw a;
      return a as RefreshReport;
    },
    notify: (n) async => told.add(n),
    now: () => now,
    startDelay: const Duration(minutes: 2),
    every: const Duration(hours: 1),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    net = const NetworkKind();
    rounds = [];
    proceeds = [];
    now = DateTime(2026, 12, 5);
    told = [];
    answer = () => RefreshReport()..added.addAll({1: 2, 2: 0, 3: 1});
  });

  test('first look after the delay, then every hour; a round asks for podcasts a day old', () {
    fakeAsync((t) {
      final c = build()..start();
      t.elapse(const Duration(minutes: 1));
      expect(rounds, isEmpty);
      t.elapse(const Duration(minutes: 1, seconds: 1));
      expect(rounds, [kPodcastCheckEvery]);
      expect(told, [3]);
      t.elapse(const Duration(hours: 3));
      expect(rounds.length, 4);
      c.dispose();
      t.elapse(const Duration(hours: 3));
      expect(rounds.length, 4);
    });
  });

  test('no notification when nothing is new', () {
    fakeAsync((t) {
      answer = () => RefreshReport()..added.addAll({1: 0});
      build().tick();
      t.flushMicrotasks();
      expect(rounds.length, 1);
      expect(told, isEmpty);
    });
  });

  test('switched off, offline, or metered without mobile data: nothing is asked', () async {
    SharedPreferences.setMockInitialValues({'podcastsBackground': false});
    store = SettingsStore(await SharedPreferences.getInstance());
    expect(await build().tick(), isNull);
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    net = const NetworkKind(online: false);
    expect(await build().tick(), isNull);
    net = const NetworkKind(metered: true);
    expect(await build().tick(), isNull);
    expect(rounds, isEmpty);
  });

  test('metered network is fine with the general «Usa i dati mobili» on', () async {
    SharedPreferences.setMockInitialValues({'mobileData': true});
    store = SettingsStore(await SharedPreferences.getInstance());
    net = const NetworkKind(metered: true);
    expect(await build().tick(), 3);
  });

  test('a failed round is logged and the next hour tries again', () {
    fakeAsync((t) {
      answer = () => Exception('boom');
      build().start();
      t.elapse(const Duration(hours: 2));
      expect(rounds.length, 2);
      expect(told, isEmpty);
    });
  });

  test('two looks at once run one round', () async {
    final c = build();
    final a = c.tick();
    final b = c.tick();
    expect(await b, isNull);
    expect(await a, 3);
    expect(rounds.length, 1);
  });

  test('a round with a failed feed waits a day before the next one', () async {
    answer = () => RefreshReport()..failed[1] = const PodcastException(PodcastErrorKind.network, 'x');
    final c = build();
    await c.tick();
    now = now.add(const Duration(hours: 23));
    expect(await c.tick(), isNull);
    now = now.add(const Duration(hours: 2));
    await c.tick();
    expect(rounds.length, 2);
  });

  test('the network is looked at again before each feed', () async {
    final c = build();
    await c.tick();
    final proceed = proceeds.single;
    expect(await proceed(), isTrue);
    net = const NetworkKind(metered: true);
    expect(await proceed(), isFalse);
    net = const NetworkKind(online: false);
    expect(await proceed(), isFalse);
  });
}
