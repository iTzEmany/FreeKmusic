import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/episode_bookmarks.dart';
import 'package:codecore/services/audio/listen_tracker.dart';
import 'package:codecore/services/audio/load_failure_policy.dart';
import 'package:codecore/services/audio/load_state.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/radio_session.dart';
import 'package:flutter_test/flutter_test.dart';

class _Backend extends Fake implements AudioBackend {}

class _Radio extends Fake implements RadioSession {}

class _Listen extends Fake implements ListenTracker {}

class _Bookmarks extends Fake implements EpisodeBookmarks {}

LoadFailurePolicy _policy() => LoadFailurePolicy(
      backend: _Backend(),
      queue: PlayQueue(),
      ls: LoadState(),
      radio: _Radio(),
      listen: _Listen(),
      bookmarks: _Bookmarks(),
      online: () => null,
      current: () => null,
      position: () => Duration.zero,
      lengthOf: (_) => 0,
      disposed: () => false,
      unpark: () {},
      publish: (_) {},
      clearWindow: () {},
      dropCurrent: () {},
      nextInQueue: ({bool auto = false}) => null,
      loadCurrent: ({required bool play}) async {},
      onError: (_) {},
      audioPermission: () => null,
      onLanFailed: () => null,
    );

void main() {
  test('takeInterruptedRetry allows two retries, then resets', () {
    final p = _policy();
    expect([for (var i = 0; i < 4; i++) p.takeInterruptedRetry()], [true, true, false, true]);
  });

  test('onLoaded and resetErrors clear the counters; only onLoaded re-arms the permission note', () {
    final p = _policy()
      ..consecutiveErrors = 2
      ..lanErrors = 1
      ..permissionReported = true;
    p.takeInterruptedRetry();
    p.takeInterruptedRetry();
    p.resetErrors();
    expect([p.consecutiveErrors, p.lanErrors, p.permissionReported], [0, 0, true]);
    expect(p.takeInterruptedRetry(), isTrue, reason: 'resetErrors cleared the retries');
    p.onLoaded();
    expect(p.permissionReported, isFalse);
  });
}
