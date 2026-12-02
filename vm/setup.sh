#!/usr/bin/env bash
# setup.sh: one-time setup of the VM (Ubuntu 24.04, e2-standard-8).
#
# Usage (on the VM):   bash setup.sh
#
# What it does (safe to re-run):
#   1. installs git, curl, Docker Engine, uv, harbor==0.20.0 (with websockets) and gh
#   2. needs `gh auth login` once (the notebook repo is private); it stops and tells you if that is missing
#   3. clones ple, ple-harness and ple-lab-notebook into ~/ADK
#   4. reminds you to create ~/ADK/ple/local.env (it never writes keys)
#
# Not run on the laptop. Lines marked "VERIFY ON VM" are the ones most likely to need a tweak.
set -euo pipefail

ADK="${ADK:-$HOME/ADK}"
mkdir -p "$ADK"

echo "== apt packages =="
sudo apt-get update -y
sudo apt-get install -y git curl ca-certificates

echo "== Docker =="
if ! command -v docker >/dev/null; then
  # VERIFY ON VM: Docker's convenience script supports Ubuntu 24.04
  curl -fsSL https://get.docker.com | sudo sh
fi
if ! id -nG "$USER" | grep -qw docker; then
  sudo usermod -aG docker "$USER"
  echo "NOTE: added $USER to the docker group. Log out and back in (or run 'newgrp docker') before docker works without sudo."
fi

echo "== uv =="
if ! command -v uv >/dev/null; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
export PATH="$HOME/.local/bin:$PATH"

echo "== harbor 0.20.0 =="
uv tool install harbor==0.20.0 --with websockets   # VERIFY ON VM: re-running prints 'already installed'; add --force if it complains

echo "== gh =="
if ! command -v gh >/dev/null; then
  # VERIFY ON VM: GitHub CLI apt repo steps from cli.github.com/packages
  sudo mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
  sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y gh
fi

gh_ok=0
if gh auth status >/dev/null 2>&1; then
  gh_ok=1
  gh auth setup-git
else
  echo "gh is not logged in: that is fine if ple-harness and ple-lab-notebook were copied to $ADK already (scp)."
  echo "Otherwise run 'gh auth login' and re-run this script."
fi

echo "== repos in $ADK =="
# ple is public: plain https. The two private repos need gh auth, or must already be in $ADK (copied from the laptop).
if [ -d "$ADK/ple/.git" ]; then
  git -C "$ADK/ple" pull --ff-only || echo "warning: could not pull ple"
else
  # ple/ may already hold local.env, so clone into a temp dir and move the .git over it
  git clone https://github.com/google-research/ple "$ADK/ple.tmp"
  cp -a "$ADK/ple.tmp/." "$ADK/ple/"
  rm -rf "$ADK/ple.tmp"
fi
for repo in ple-harness ple-lab-notebook; do
  if [ -d "$ADK/$repo/.git" ]; then
    echo "$repo is there"
    if [ "$gh_ok" = 1 ]; then git -C "$ADK/$repo" pull --ff-only || echo "warning: could not pull $repo"; fi
  elif [ "$gh_ok" = 1 ]; then
    gh repo clone "phucthaiv02/$repo" "$ADK/$repo"
  else
    echo "STOP: $ADK/$repo is missing and gh is not logged in. scp it from the laptop, or run 'gh auth login'."
    exit 1
  fi
done

echo
echo "== done =="
if [ ! -f "$ADK/ple/local.env" ]; then
  cat <<EOF
NEXT: create $ADK/ple/local.env with these lines (real values, no quotes; the file is gitignored):
    MODEL_API_KEY=<DeepSeek API key>
    HF_TOKEN=<Hugging Face read token; accept the dataset terms on the dataset page first>
  then: chmod 600 $ADK/ple/local.env
EOF
else
  echo "$ADK/ple/local.env already exists."
fi
echo "Docker check: run 'docker run --rm hello-world' (after re-login if you were just added to the docker group)."
