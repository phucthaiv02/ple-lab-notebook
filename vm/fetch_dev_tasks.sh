#!/usr/bin/env bash
# fetch_dev_tasks.sh: download the dev tasks' INPUT files to ~/ADK/dev-tasks (outside the repos), for the unit tests.
#
# Usage (on the VM):   bash fetch_dev_tasks.sh
#
# Per ple/eval/README.md the tasks are the Hugging Face dataset named by tasks_repo in ple/eval/dev_set.yaml,
# at the commit pinned by tasks_revision. Needs HF_TOKEN in ~/ADK/ple/local.env and the dataset terms accepted.
#
# Only each task's environment/ folder is downloaded (allow-list), and tests/ and solution/ are excluded
# again on top, so graders and reference answers never land on disk next to the harness.
# This is separate from the cache eval/run.py fills (~/.cache/plebench/tasks/...), which the eval still uses.
#
# Not run on the laptop. VERIFY ON VM: the dataset layout is tasks/<id>/environment/...; if the final listing
# is empty, look at `uv run hf download --help` and the dataset's file tree, then adjust INCLUDE below.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$here/lib.sh"
need_repos
export PATH="$HOME/.local/bin:$PATH"

load_env_file "$PLE/local.env"
[ -n "${HF_TOKEN:-}" ] || die "HF_TOKEN is empty in $PLE/local.env"

repo="$(sed -n 's/^tasks_repo:[[:space:]]*//p' "$PLE/eval/dev_set.yaml" | head -n1)"
rev="$(sed -n 's/^tasks_revision:[[:space:]]*//p' "$PLE/eval/dev_set.yaml" | head -n1)"
[ -n "$repo" ] && [ -n "$rev" ] || die "could not read tasks_repo / tasks_revision from dev_set.yaml"
echo "dataset $repo @ $rev -> $DEV_TASKS"

INCLUDE='tasks/*/environment/*'
mkdir -p "$DEV_TASKS"
cd "$PLE"
# VERIFY ON VM: flags of the hf CLI (huggingface_hub): --repo-type, --revision, --local-dir, --include, --exclude
uv run hf download "$repo" \
  --repo-type dataset \
  --revision "$rev" \
  --local-dir "$DEV_TASKS" \
  --include "$INCLUDE" \
  --exclude 'tasks/*/tests/*' \
  --exclude 'tasks/*/solution/*'

echo
echo "== what was downloaded =="
n_tasks="$(find "$DEV_TASKS/tasks" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)"
echo "task folders: $n_tasks"
for ext in pdf dxf ifc xlsx; do
  echo "  .$ext files: $(find "$DEV_TASKS" -type f -iname "*.$ext" | wc -l)"
done
du -sh "$DEV_TASKS"
# Safety check: nothing grader-like may be on disk.
if find "$DEV_TASKS" \( -type d \( -name tests -o -name solution -o -name solutions \) \) | grep -q .; then
  echo "WARNING: a tests/ or solution/ folder is on disk under $DEV_TASKS. Delete it:"
  find "$DEV_TASKS" -type d \( -name tests -o -name solution -o -name solutions \)
  exit 1
fi
echo "ok: no tests/ or solution/ folders under $DEV_TASKS"
