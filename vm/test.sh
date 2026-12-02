#!/usr/bin/env bash
# test.sh: run the harness unit tests (harness_tests/) on a ple-harness branch.
#
# Usage (on the VM):   bash test.sh <branch>        e.g. bash test.sh exp/tools
#
# Checks out the branch (from origin, after a fetch) into a throwaway worktree under ~/ADK/worktrees,
# installs the dependencies in a temporary uv environment, and runs the tests with
# DEV_TASKS_DIR=~/ADK/dev-tasks (override by exporting DEV_TASKS_DIR first). Task-input tests are skipped
# when that folder is missing; run fetch_dev_tasks.sh first for the full set.
#
# Not run on the laptop. VERIFY ON VM: `uv run --no-project --with-requirements` and the unittest discovery flags.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$here/lib.sh"
need_repos
export PATH="$HOME/.local/bin:$PATH"

branch="${1:-}"
[ -n "$branch" ] || die "usage: bash test.sh <branch>"

tree="$(make_worktree "$branch" "test")"
trap 'drop_worktree "$tree"' EXIT
echo "branch $branch at $(git -C "$tree" rev-parse --short HEAD), worktree $tree"

[ -d "$tree/harness_tests" ] || die "branch '$branch' has no harness_tests/ folder (it is on exp/tools, not main)"

export DEV_TASKS_DIR="${DEV_TASKS_DIR:-$DEV_TASKS}"
if [ -d "$DEV_TASKS_DIR" ]; then
  echo "DEV_TASKS_DIR=$DEV_TASKS_DIR"
else
  echo "warning: $DEV_TASKS_DIR not found; task-input tests will be skipped"
fi

cd "$tree"
# stdlib unittest; the libraries come from requirements.txt in a throwaway environment
uv run --no-project --python 3.12 --with-requirements requirements.txt \
  python -m unittest discover -s harness_tests -t . -v
echo "tests finished for $branch @ $(git rev-parse HEAD)"
