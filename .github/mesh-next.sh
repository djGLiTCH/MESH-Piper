#!/usr/bin/env bash
# Prints Piper's releases that this branch has not built yet, oldest first, one to a line. Piper's release tags come on
# its input, one to a line, and each tag's commit is at refs/piper-tags/<tag>. The last one built is the highest whose
# commit is in the one .github/PIPER_COMMIT names. A release with a lower version than that, such as a later fix to an
# older Piper, is left out, as building it would take the branch back.
set -euo pipefail
piper="$(tr -d '[:space:]' < .github/PIPER_COMMIT)"
missed=()
while read -r tag; do
  # A tag not fetched is no sign of a release missed, so it stops here.
  git rev-parse -q --verify "refs/piper-tags/$tag^{commit}" > /dev/null || { echo "Piper's tag $tag was not fetched." >&2; exit 1; }
  if git merge-base --is-ancestor "refs/piper-tags/$tag^{commit}" "$piper"; then missed=(); else missed+=("$tag"); fi
done < <(tr -d '\r' | { grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true; } | sort -V)
if [ ${#missed[@]} -gt 0 ]; then printf '%s\n' "${missed[@]}"; fi
