#!/usr/bin/env bash
# check.sh: run `kit check` on a ple-harness branch and report the bundle size.
#
# Usage (on the VM):   bash check.sh <branch>        e.g. bash check.sh main   or   bash check.sh exp/tools
#
# Runs, from ~/ADK/ple:   uv run python -m kit check <worktree of the branch> --env-file local.env
# It builds the bundle, starts the server behind the egress proxy, tests model connectivity and runs a smoke
# task and an MCP task. It uses the model in the entry's submission.yaml (DeepSeek through MODEL_API_KEY in local.env),
# so it spends a little API credit.
# Afterwards it prints the size of the bundle (limit: 2 GiB packed) from the kit's work directory.
#
# Not run on the laptop. VERIFY ON VM: kit check flags, and the work directory ~/.cache/plebench/<name>/bundle.tar.gz.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$here/lib.sh"
need_repos
export PATH="$HOME/.local/bin:$PATH"

branch="${1:-}"
[ -n "$branch" ] || die "usage: bash check.sh <branch>"
[ -f "$PLE/local.env" ] || die "$PLE/local.env not found"

tree="$(make_worktree "$branch" "check")"
trap 'drop_worktree "$tree"' EXIT
sha="$(git -C "$tree" rev-parse HEAD)"
echo "checking $branch @ $sha"

name="$(sed -n 's/^name:[[:space:]]*//p' "$tree/submission.yaml" | head -n1)"
[ -n "$name" ] || die "no name: in submission.yaml"

cd "$PLE"
set +e
uv run python -m kit check "$tree" --env-file local.env
rc=$?
set -e

echo
echo "== bundle size =="
bundle="$HOME/.cache/plebench/$name/bundle.tar.gz"
if [ -f "$bundle" ]; then
  bytes="$(stat -c %s "$bundle")"
  echo "$bundle: $(du -h "$bundle" | cut -f1) ($bytes bytes; limit 2 GiB = 2147483648)"
  if [ "$bytes" -gt 2147483648 ]; then echo "WARNING: bundle is over 2 GiB"; fi
else
  echo "no $bundle (kit may use another work directory; look under ~/.cache/plebench)"
  du -sh "$HOME/.cache/plebench"/* 2>/dev/null || true
fi
echo "kit check exit code: $rc for $branch @ $sha"
exit "$rc"
