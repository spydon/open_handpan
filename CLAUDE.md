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
- Release with `melos version --yes && git push --follow-tags origin main`; the
  `vX.Y.Z` tag triggers the release workflow. Don't edit `CHANGELOG.md` or the
  pubspec version by hand.
- Before committing: `flutter analyze` and `flutter test`.
