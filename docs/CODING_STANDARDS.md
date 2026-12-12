# Coding standards (agents: read before touching `lib/` or `test/`)

One rule per line, with its why. Longer rules of work: `01-regole-di-lavoro.md`.

1. Family providers are `autoDispose` plus `ref.cacheFor(kFamilyCache)` (`lib/providers/cache_for.dart`); no hand-rolled `keepAlive` or `Timer`. Why: a live stream per key leaks forever. The allow-list is in `test/providers/family_autodispose_guard_test.dart`.
2. A guard allow-list has a reason per entry and an assert that each entry is still needed. Why: otherwise the list rots and hides real offenders.
3. A language-dependent user-visible value comes from `l10nFor(code)` (`lib/l10n/l10n_for.dart`, Italian fallback) and is re-read on a language change; never read the language once at startup into a long-lived object (D-1045). Why: notifications and trays stayed in the old language.
4. Tests that cannot flake: fresh temp dir (`test/support/temp_dir.dart`), no real clock or timers, await or cancel every async job, no shared state. Why: a flaky test is fixed at the root, never rerun.
Logging, UI thread, ARB/token, 600/150 file limits: `01-regole-di-lavoro.md` §4 and §5 (single source).
