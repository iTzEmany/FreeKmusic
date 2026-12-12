# Coding standards (agents: read before touching `lib/` or `test/`)

One rule per line, with its why. Longer rules of work: `01-regole-di-lavoro.md`.

1. Family providers are `autoDispose` plus `ref.cacheFor(kFamilyCache)` (`lib/providers/cache_for.dart`); no hand-rolled `keepAlive` or `Timer`. Why: a live stream per key leaks forever. The allow-list is in `test/providers/family_autodispose_guard_test.dart`.
2. A guard allow-list has a reason per entry and an assert that each entry is still needed. Why: otherwise the list rots and hides real offenders.
3. A language-dependent user-visible value comes from `l10nFor(code)` (`lib/l10n/l10n_for.dart`, Italian fallback) and is re-read on a language change; never read the language once at startup into a long-lived object (D-1045). Why: notifications and trays stayed in the old language.
4. Tests that cannot flake: fresh temp dir (`test/support/temp_dir.dart`), no real clock or timers, await or cancel every async job, no shared state. Why: a flaky test is fixed at the root, never rerun.
5. No silent `catch (_) {}`: log with `AppLog` (`lib/core/app_log.dart`). Why: swallowed errors are undebuggable; the ratchet counts them.
6. No heavy work (I/O, long DB, network, CPU) on the UI thread: `Isolate.run`/`compute`. Why: jank.
7. Visible text only from the ARB (`test/ui/no_hardcoded_strings_test.dart`); sizes and durations from `CcDims`/`CcTiming` (`lib/ui/theme/tokens.dart`, `test/ui/no_stray_dims_test.dart`). Why: one place to change, six languages.
8. File ≤ 600 lines, `build` ≤ 150 lines, generated files excluded (D-873); enforced by `scripts/guardie.sh` and `test/architecture/ratchet_test.dart`. Why: big files hide mixed duties.
