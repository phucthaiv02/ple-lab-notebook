#!/usr/bin/env bash
# run.sh: evaluate a ple-harness branch on dev tasks, then log the run in the notebook.
#
# Usage (on the VM):
#   bash run.sh <branch> <tasks|all> <variant> [NAME=value ...]
# Examples:
#   bash run.sh main      wind-diaphragm-shear,seismic-diaphragm-shear baseline
#   bash run.sh exp/tools wind-diaphragm-shear,seismic-diaphragm-shear tools-on HARNESS_TOOLS=on
#
#   <branch>   branch of ~/ADK/ple-harness (taken from origin after a fetch)
#   <tasks>    comma-separated dev task ids, or "all" for the 29 tasks
#   <variant>  short label, a-z 0-9 and '-' (2-30 chars); it names the run folder and goes in runs.csv
#   NAME=value extra settings for the SERVE container, such as HARNESS_TOOLS=on or VISION=off. They are added to
#              the `env:` block of submission.yaml in a throwaway copy, because that is the only way the kit
#              passes settings to the server. The branch itself is not changed.
# Optional shell variables: SERVED_VIA (default: the host of model_base_url), EVAL_ARGS (extra eval/run.py flags, e.g. "--trials 1").
#
# It runs: uv run python eval/run.py <copy> --env-file local.env --no-export --out runs/<variant>-<MMDD-HHMM> --tasks ...
# --no-export keeps artifacts/ untouched. Then it runs log_run.py and prints the run name.
# This spends API credit (the harness model and, with no JUDGE_* set, the same model as judge).
#
# Not run on the laptop. VERIFY ON VM: that the env override reaches the server (see the "config:" line printed at
# the end), and the layout of the run folder.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$here/lib.sh"
need_repos
export PATH="$HOME/.local/bin:$PATH"

[ "$#" -ge 3 ] || die "usage: bash run.sh <branch> <tasks|all> <variant> [NAME=value ...]"
branch="$1"; tasks="$2"; variant="$3"; shift 3
overrides=("$@")

[[ "$variant" =~ ^[a-z0-9-]{2,30}$ ]] || die "variant must be 2-30 characters of a-z, 0-9 and '-'"
for kv in "${overrides[@]}"; do
  [[ "$kv" =~ ^[A-Z][A-Z0-9_]*=.*$ ]] || die "bad override '$kv' (want NAME=value)"
  case "${kv%%=*}" in
    *KEY*|*TOKEN*|*SECRET*|*PASSWORD*) die "refusing to put '${kv%%=*}' in submission.yaml; keys belong in local.env" ;;
  esac
done
[ -f "$PLE/local.env" ] || die "$PLE/local.env not found"

tree="$(make_worktree "$branch" "run-$variant")"
trap 'drop_worktree "$tree"' EXIT
sha="$(git -C "$tree" rev-parse HEAD)"
echo "branch $branch @ $sha"

# Who serves the model, from the entry's model_base_url.
host="$(sed -n 's|^model_base_url:[[:space:]]*https\{0,1\}://\([^/[:space:]]*\).*|\1|p' "$tree/submission.yaml" | head -n1)"
# DeepSeek's own API charges double at peak (weekdays 01-04 and 06-10 UTC): warn and note it, do not stop.
price_note=""
if [ "$host" = "api.deepseek.com" ]; then
  dow="$(date -u +%u)"; hour="$((10#$(date -u +%H)))"
  price_note="off-peak"
  if [ "$dow" -le 5 ] && { { [ "$hour" -ge 1 ] && [ "$hour" -lt 4 ]; } || { [ "$hour" -ge 6 ] && [ "$hour" -lt 10 ]; }; }; then
    echo "WARNING: this is DeepSeek peak time (prices double)."
    price_note="peak"
  fi
fi

if [ "${#overrides[@]}" -gt 0 ]; then
  # VERIFY ON VM: PyYAML round-trips submission.yaml (comments are dropped in this throwaway copy only)
  uv run --no-project --with pyyaml python - "$tree/submission.yaml" "${overrides[@]}" <<'PY'
import sys, yaml
path, pairs = sys.argv[1], sys.argv[2:]
with open(path) as f:
    spec = yaml.safe_load(f)
env = spec.get("env") or {}
for kv in pairs:
    key, _, value = kv.partition("=")
    env[key] = str(value)
spec["env"] = env
with open(path, "w") as f:
    yaml.safe_dump(spec, f, sort_keys=False, default_flow_style=False, width=10000)
print("serve env now:", env)
PY
fi

stamp="$(date -u +%m%d-%H%M)"
run="$variant-$stamp"
out="$PLE/runs/$run"
mkdir -p "$PLE/runs"

args=("$tree" --env-file local.env --no-export --out "$out")
if [ "$tasks" != "all" ]; then args+=(--tasks "$tasks"); fi
# shellcheck disable=SC2206
if [ -n "${EVAL_ARGS:-}" ]; then args+=(${EVAL_ARGS}); fi

cd "$PLE"
echo "== eval/run.py ${args[*]} =="
set +e   # eval/run.py exits 1 when a task is unmeasured; the run must still be logged
uv run python eval/run.py "${args[@]}"
rc=$?
set -e
echo "eval/run.py exit code: $rc (0 ok, 1 some task unmeasured or artifacts unusable, 130 interrupted)"

if [ ! -f "$out/results.json" ]; then
  echo "no $out/results.json: nothing to log. Look at $out/attempt1/harbor.log"
  exit "$rc"
fi

echo "== log_run.py =="
dirty="clean"; if [ "${#overrides[@]}" -gt 0 ]; then dirty="env overrides: ${overrides[*]}"; fi
notes="branch=$branch sha=$sha $dirty tasks=$tasks $price_note machine=$(hostname) vm"
uv run --with pyyaml python "$NOTEBOOK/log_run.py" "runs/$run" "$NOTEBOOK" "$variant" "${SERVED_VIA:-$host}" "$notes"

echo
echo "== proof of the active config (from the serve logs) =="
grep -rhoE --include='*.txt' --include='*.log' 'config: HARNESS_TOOLS=[^"]*' "$out" 2>/dev/null | sort | uniq -c | head -n 5 \
  || echo "(no 'config:' line found; check $out/attempt1/jobs/*/*/agent/)"

echo
echo "RUN NAME: $run"
echo "run folder: $out"
echo "commit: $sha ($branch)"
echo "next: fill cost_usd in $NOTEBOOK/runs.csv from prices.md, triage tasks below 1.0 into failures.csv,"
echo "      then (only after this commit was evaluated) tag it:  git -C $HARNESS tag run-<MMDD>-<letter> $sha"
echo "      and commit + push the notebook."
exit "$rc"
