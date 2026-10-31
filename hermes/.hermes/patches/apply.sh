#!/usr/bin/env bash
# Re-apply our local Hermes patches (every *.patch next to this script) to the
# Hermes checkout. Idempotent: an already-applied patch is skipped.
# `hermes update` normally carries local edits through its autostash; run this
# when it reports a conflict or the patch went missing. The TUI rebuilds
# ui-tui/dist on its next launch, so nothing else is needed.
set -euo pipefail

repo="${HERMES_HOME:-$HOME/.hermes}/hermes-agent"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
status=0

for patch in "$dir"/*.patch; do
  [ -e "$patch" ] || continue
  name="$(basename "$patch")"
  if git -C "$repo" apply --reverse --check "$patch" 2>/dev/null; then
    echo "already applied: $name"
  elif git -C "$repo" apply "$patch" 2>/dev/null; then
    echo "applied: $name"
  elif git -C "$repo" apply --3way "$patch"; then
    # --3way stages the result; keep it a plain working-tree edit like the others.
    git -C "$repo" reset -q -- $(sed -n 's|^+++ b/||p' "$patch")
    echo "applied (3-way merge): $name"
  else
    echo "FAILED: $name (upstream changed these lines; refresh the patch)" >&2
    status=1
  fi
done

exit "$status"
