#!/usr/bin/env bash
# Applies the patch stack to a checkout of upstream, in the order of `series`.
#
#   scripts/apply.sh <checkout>          every patch that applies becomes one commit; one that doesn't is
#                                        skipped and listed, and the ones after it still get their turn
#   scripts/apply.sh <checkout> --stop   stops at the first patch that doesn't apply and leaves its conflicts
#                                        in the checkout, to refresh it (see README)
#
# Exit 0 when every patch applied, 2 when some were skipped, 1 on --stop at a conflict.
set -euo pipefail

stack=$(cd "$(dirname "$0")/.." && pwd)
checkout=${1:?usage: scripts/apply.sh <checkout> [--stop]}
mode=${2:-}
cd "$checkout"

git config user.name > /dev/null || git config user.name "patch stack"
git config user.email > /dev/null || git config user.email "patch-stack@users.noreply.github.com"

applied=()
skipped=()
log=$(mktemp)
while IFS= read -r patch || [[ -n "$patch" ]]; do
  [[ -z "$patch" || "$patch" == \#* ]] && continue
  if git am --3way --quiet "$stack/patches/$patch" > "$log" 2>&1; then
    applied+=("$patch")
    echo "applied  $patch"
    continue
  fi
  if [[ "$mode" == "--stop" ]]; then
    cat "$log"
    echo "stopped at $patch: fix the conflicts in $checkout, then see README (Refreshing a patch)."
    exit 1
  fi
  # A patch that git am couldn't even read leaves no session to abort.
  git am --abort > /dev/null 2>&1 || git reset --quiet --hard
  skipped+=("$patch")
  echo "SKIPPED  $patch"
  sed 's/^/         /' "$log"
done < "$stack/series"
rm -f "$log"

echo "${#applied[@]} applied, ${#skipped[@]} skipped, on $(git rev-parse --short "HEAD~${#applied[@]}")"

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### Patch stack on upstream $(git rev-parse --short "HEAD~${#applied[@]}")"
    echo
    for p in "${applied[@]}"; do echo "- ✅ $p"; done
    for p in "${skipped[@]}"; do echo "- ❌ $p (doesn't apply: refresh it)"; done
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "skipped=${#skipped[@]}" >> "$GITHUB_OUTPUT"
  echo "upstream=$(git rev-parse --short "HEAD~${#applied[@]}")" >> "$GITHUB_OUTPUT"
  echo "stack=$(git -C "$stack" rev-parse --short=9 HEAD)" >> "$GITHUB_OUTPUT"
fi

[[ ${#skipped[@]} -eq 0 ]] || exit 2
