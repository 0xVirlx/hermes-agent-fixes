#!/usr/bin/env bash
set -euo pipefail

target="${1:-${HERMES_AGENT_DIR:-$HOME/.hermes/hermes-agent}}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
patch="$here/patches/preflight-lock-busy-overflow.patch"

if ! git -C "$target" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "No git repository at $target" >&2
  exit 2
fi

if git -C "$target" apply --reverse --check "$patch" >/dev/null 2>&1; then
  echo "Already applied in $target"
  exit 0
fi

git -C "$target" apply --check "$patch"
git -C "$target" apply "$patch"
echo "Applied to $target"
echo "Restart the gateway: hermes gateway restart --detach -y"
echo "Then verify: cd $target && python -m pytest tests/agent/test_preflight_lock_busy_overflow.py -q"
