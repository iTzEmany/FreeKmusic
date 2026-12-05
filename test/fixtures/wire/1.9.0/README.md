# Wire fixtures of v1.9.0

Provenance: tag `v1.9.0` = commit `05c91a59c9a240fc691305877d2706db5f3bf8d6`. The payloads were produced by the real v1.9.0
encoders; the generators are in `tool/fixture_generators/` (`gen_181_jam.dart`, `gen_181_share_test.dart`, ...).

Regenerate: check out the tag in a throwaway worktree, copy the generator into its `tool/`, run it
(`GEN_OUT=<dir> flutter test tool/gen_181_share_test.dart` for the `_test.dart` ones, `dart` for the plain ones), copy the output here.

Exceptions:
- `continue/state_lan_servable.json` is HAND-WRITTEN in the D-849 format (v1.9.0 does not write it).
- `tls/key.pem` is a throwaway test identity generated for these fixtures. It is never a real secret.
