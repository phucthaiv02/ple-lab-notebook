# vm/: everything that runs, runs here

Rule for this project: the laptop only edits code (read, edit, git). Every test, `kit check` and eval runs on the VM
(Ubuntu 24.04, e2-standard-8, folder `~/ADK`) through these scripts. None of them was run on the laptop; they were written
without being executed, so expect to fix small things on the first run. `# VERIFY ON VM:` marks the likely spots.

None of the scripts holds a key. Keys live in `~/ADK/ple/local.env` (`MODEL_API_KEY`, `HF_TOKEN`), which is gitignored.

## Order

First get these scripts onto the VM (the notebook repo is private, so use `gh`, or `git clone` with a token):

```bash
# on the VM, once
sudo apt-get update && sudo apt-get install -y git curl
git clone https://github.com/phucthaiv02/ple-lab-notebook ~/ADK/ple-lab-notebook   # asks for credentials (repo is private)
```

Then, from `~/ADK/ple-lab-notebook/vm`:

| step | command | spends API credit? |
|---|---|---|
| 1. setup | `bash setup.sh` (re-run after `gh auth login`; log out/in once for the docker group) | no |
| 1b. keys | create `~/ADK/ple/local.env` with `MODEL_API_KEY=...` and `HF_TOKEN=...`, then `chmod 600` it | no |
| 2. dev tasks | `bash fetch_dev_tasks.sh` (inputs only, to `~/ADK/dev-tasks`) | no |
| 3. unit tests | `bash test.sh exp/tools` | no |
| 4. kit check | `bash check.sh main`, then `bash check.sh exp/tools` | a little |
| 5. baseline | `bash run.sh main wind-diaphragm-shear,seismic-diaphragm-shear baseline` | yes |
| 6. comparison | `bash run.sh exp/tools wind-diaphragm-shear,seismic-diaphragm-shear tools-on HARNESS_TOOLS=on` | yes |

If step 3 fails, fix the code on the laptop, push, and re-run step 3 before spending anything on steps 5 and 6.

## Scripts

- `lib.sh`: shared paths and helpers (sourced, not run).
- `setup.sh`: Docker, uv, `harbor==0.20.0` with `websockets`, `gh`; clones the three repos into `~/ADK`.
- `fetch_dev_tasks.sh`: task input files to `~/ADK/dev-tasks`, outside the repos. Only `environment/` folders are
  downloaded and it refuses to leave `tests/` or `solution/` on disk.
- `test.sh <branch>`: `harness_tests/` with `DEV_TASKS_DIR=~/ADK/dev-tasks`.
- `check.sh <branch>`: `kit check` and the bundle size (limit 2 GiB).
- `run.sh <branch> <tasks|all> <variant> [NAME=value ...]`: `eval/run.py ... --no-export`, then `log_run.py`, then prints
  `RUN NAME: ...`. Extra `NAME=value` settings reach the server through a throwaway copy of `submission.yaml`.

All scripts check out the branch from `origin` into a throwaway worktree under `~/ADK/worktrees`, so they never change
the branch you have checked out and they test what was pushed. Push first.

## After a run

1. Note the `RUN NAME` and the commit it printed. Only now may that commit be tagged `run-<MMDD>-<letter>`.
2. Fill `cost_usd` in `runs.csv` from `prices.md`, add failures to `failures.csv`, and write the ablation entry
   (see the `ple-lab-notebook` skill). The baseline vs `tools-on` pair is one ablation: A = baseline, B = tools-on.
3. Commit and push the notebook (`runs/` stays out; only `results.json` and cited transcripts go to `archive/<run>/`).
4. Both runs use two tasks and one trial: LLM-graded scores move a few points between calls, so treat small differences
   as noise. These two tasks are `checks`-graded, which is the more reliable signal.

## Turn the VM off when you are done

```bash
sudo shutdown -h now        # or: gcloud compute instances stop <vm-name>   (from a machine with gcloud)
```

A stopped VM still bills for its disk but not for the CPU. Evals can run for hours (up to 6 h per task), so check
`docker ps` and the run's `harbor.log` before you stop it, or you will kill a run in progress.
