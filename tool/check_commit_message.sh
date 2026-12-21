#!/usr/bin/env bash
# Checks that commit messages follow Conventional Commits
# (https://www.conventionalcommits.org), which `melos version` reads to pick
# the next version and write CHANGELOG.md.
#
#   tool/check_commit_message.sh FILE        # check the message in FILE
#   tool/check_commit_message.sh --range A..B # check every commit in a range
set -euo pipefail

pattern='^((feat|fix|bug|perf|refactor|revert|docs|test|build|ci|chore|style)(\([a-z0-9_./-]+\))?!?: [^ ].*|Merge .+|Revert ".+")$'

check() {
  local subject=$1 where=$2
  if ! [[ $subject =~ $pattern ]]; then
    cat >&2 <<MSG
$where is not a Conventional Commit:
  $subject

Use "type(optional scope): description", for example:
  feat: add a 12 note scale
  fix(audio): ignore clicks from the phone speaker
  docs: explain calibration in the README
Types: feat, fix, perf, refactor, revert, docs, test, build, ci, chore, style.
Add ! after the type (feat!: ...) for breaking changes.
MSG
    return 1
  fi
}

if [[ ${1:-} == --range ]]; then
  failed=0
  while IFS=$'\t' read -r sha subject; do
    check "$subject" "Commit ${sha:0:7}" || failed=1
  done < <(git log --no-merges --format=$'%H\t%s' "$2")
  exit $failed
fi

subject=$(grep -v '^#' "$1" | head -n 1)
check "$subject" "The commit message"
