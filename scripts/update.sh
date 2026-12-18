#!/usr/bin/env bash
# Runs on the server every minute (systemd timer dtist-update.timer, set up by terraform/user-data.sh.tftpl).
# If the branch on GitHub has new commits: update the working copy and run deploy.sh.
# Log: journalctl -u dtist-update
set -euo pipefail
cd "$(dirname "$0")/.."

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
git fetch --quiet origin "$BRANCH"

LOCAL="$(git rev-parse HEAD)"
REMOTE="$(git rev-parse "origin/$BRANCH")"
if [ "$LOCAL" = "$REMOTE" ]; then
  exit 0   # nothing new
fi

echo "==> New commit: ${LOCAL:0:7} -> ${REMOTE:0:7}, redeploying"
git reset --hard "origin/$BRANCH"
bash scripts/deploy.sh
