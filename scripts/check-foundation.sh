#!/usr/bin/env bash
# Static checks for the hulk-gki-6.18 foundation repository only.
# Builds nothing and never touches a device.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

required=(
  README.md
  LICENSE
  NOTICE.md
  .gitignore
  docs/PLAN.md
  docs/BASELINE.md
  docs/UPSTREAM.md
  config/upstreams.env
  overlay/README.md
  scripts/README.md
  scripts/check-foundation.sh
)

for f in "${required[@]}"; do
  [ -f "$f" ] || { echo "FAIL: missing required file: $f" >&2; exit 1; }
done

# Keep total content well under 1 MiB and no single file above 256 KiB.
total="$(find . -path ./.git -prune -o -type f -printf '%s\n' | awk '{s+=$1} END {print s+0}')"
if [ "$total" -ge 1048576 ]; then
  echo "FAIL: repository content is ${total} bytes (limit 1 MiB)" >&2
  exit 1
fi
big="$(find . -path ./.git -prune -o -type f -size +256k -print)"
if [ -n "$big" ]; then
  echo "FAIL: files larger than 256 KiB found:" >&2
  echo "$big" >&2
  exit 1
fi

# No binary artifacts or archives allowed in the foundation repository.
bad="$(find . -path ./.git -prune -o -type f \( \
  -name '*.img' -o -name '*.ko' -o -name '*.dtb' -o -name '*.dtbo' \
  -o -name '*.zip' -o -name '*.lz4' -o -name '*.so' -o -name '*.bin' \
  -o -name '*.o' -o -name '*.a' \) -print)"
if [ -n "$bad" ]; then
  echo "FAIL: binary artifacts not allowed:" >&2
  echo "$bad" >&2
  exit 1
fi

# Catch accidentally pasted GitHub tokens (without echoing matches).
if grep -rInE 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|gho_[A-Za-z0-9]{20,}' \
    --exclude-dir=.git --exclude='check-foundation.sh' . >/dev/null 2>&1; then
  echo "FAIL: possible GitHub token pattern found in repository" >&2
  exit 1
fi

# Pins must be present and non-empty.
for key in \
  KERNEL_REPO_URL KERNEL_BRANCH KERNEL_COMMIT \
  MODULES_REPO_URL MODULES_BRANCH MODULES_COMMIT \
  RELEASE_TAG RELEASE_ASSET RELEASE_ASSET_SHA256; do
  grep -qE "^${key}=.+" config/upstreams.env || { echo "FAIL: missing pin $key" >&2; exit 1; }
done

# No CI workflow until Phase 4 has real build inputs.
if [ -d .github/workflows ]; then
  echo "FAIL: CI workflow present before Phase 4 build inputs exist" >&2
  exit 1
fi

echo "foundation checks passed (${total} bytes across repository files)"
