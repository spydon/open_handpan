# Open Handpan

- Push directly to `main`; no branches or pull requests.
- Every commit message must follow
  [Conventional Commits](https://www.conventionalcommits.org):
  `type(optional scope): description`, with types `feat`, `fix`, `perf`,
  `refactor`, `revert`, `docs`, `test`, `build`, `ci`, `chore`, `style`, and
  `!` after the type for breaking changes. `melos version` builds the version
  bump and `CHANGELOG.md` from them, and CI rejects other messages
  (`tool/check_commit_message.sh`; local hook via
  `git config core.hooksPath .githooks`).
- No AI attribution in commit messages or authors (`Co-Authored-By: Claude`,
  "Generated with ..."): the same hook rejects it
  (`tool/check_ai_attribution.sh`), and CI rejects it in pull requests.
- One logical change per commit: each `feat`/`fix` subject becomes a line in
  the changelog, so write it as one (lowercase, no trailing period, with a
  scope such as `audio`, `lesson` or `calibration` where it helps). Use
  `refactor`, `test`, `docs`, `chore`, `ci` or `build` for changes users
  don't see.
- Release with `melos version --yes && git push --follow-tags origin main`, run
  on the `main` branch (melos refuses other branches, so not from a worktree on
  another branch); the `vX.Y.Z` tag triggers the release workflow. Don't edit
  `CHANGELOG.md` or the pubspec version by hand.
- Before committing: `flutter analyze` and `flutter test`.
