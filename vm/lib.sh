# Shared helpers for the vm/*.sh scripts. Source it, do not run it.
# Not run or syntax-checked on the laptop; it was written to be run on the VM.
#
# Layout it assumes (all under ~/ADK, override with ADK=...):
#   ple/  ple-harness/  ple-lab-notebook/   the three repos
#   dev-tasks/                              task inputs for the unit tests (outside the repos)
#   worktrees/                              throwaway checkouts of ple-harness branches

set -euo pipefail

ADK="${ADK:-$HOME/ADK}"
PLE="$ADK/ple"
HARNESS="$ADK/ple-harness"
NOTEBOOK="$ADK/ple-lab-notebook"
DEV_TASKS="$ADK/dev-tasks"
WORKTREES="$ADK/worktrees"

die() { echo "error: $*" >&2; exit 1; }

need_repos() {
  for d in "$PLE" "$HARNESS" "$NOTEBOOK"; do
    [ -d "$d/.git" ] || die "$d is not a git repo; run vm/setup.sh first"
  done
}

# load_env_file FILE: export NAME=value lines from FILE without printing them.
load_env_file() {
  [ -f "$1" ] || die "$1 not found; create it (see vm/README.md)"
  set -a
  # shellcheck disable=SC1090
  . "$1"
  set +a
}

# resolve_ref BRANCH: print the commit of origin/BRANCH, else local BRANCH.
resolve_ref() {
  git -C "$HARNESS" fetch origin --quiet --prune || echo "warning: git fetch failed; using what is local" >&2
  git -C "$HARNESS" rev-parse --verify -q "refs/remotes/origin/$1^{commit}" \
    || git -C "$HARNESS" rev-parse --verify -q "refs/heads/$1^{commit}" \
    || die "branch '$1' not found in $HARNESS (pushed to origin?)"
}

# make_worktree BRANCH NAME: check BRANCH out (detached) into $WORKTREES/NAME and print the path.
# The tree is throwaway: the branch itself is never modified.
make_worktree() {
  local ref dir="$WORKTREES/$2"
  ref="$(resolve_ref "$1")"
  mkdir -p "$WORKTREES"
  if [ -e "$dir" ]; then
    git -C "$HARNESS" worktree remove --force "$dir" >/dev/null 2>&1 || rm -rf "$dir"
    git -C "$HARNESS" worktree prune
  fi
  git -C "$HARNESS" worktree add --detach "$dir" "$ref" >/dev/null
  echo "$dir"
}

drop_worktree() {
  git -C "$HARNESS" worktree remove --force "$1" >/dev/null 2>&1 || true
  git -C "$HARNESS" worktree prune
}
