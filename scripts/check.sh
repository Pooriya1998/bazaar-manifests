#!/usr/bin/env bash
# Validate every app manifest in apps/ before it reaches the review queue.
set -euo pipefail

shopt -s nullglob
manifests=(apps/*.json)
errors=0

if [ "${#manifests[@]}" -eq 0 ]; then
  echo "ERROR: no manifest found in apps/"
  exit 1
fi

for file in "${manifests[@]}"; do
  if ! jq -e . "$file" > /dev/null 2>&1; then
    echo "ERROR: $file is not valid JSON"
    errors=$((errors + 1))
    continue
  fi

  package=$(jq -r '.package // ""' "$file")
  version_code=$(jq -r '.version_code // ""' "$file")
  min_sdk=$(jq -r '.min_sdk // ""' "$file")

  if ! [[ "$package" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]]; then
    echo "ERROR: $file: package '$package' is not a valid Android package name"
    errors=$((errors + 1))
  fi
  if ! [[ "$version_code" =~ ^[1-9][0-9]*$ ]]; then
    echo "ERROR: $file: version_code must be a positive integer"
    errors=$((errors + 1))
  fi
  if ! [[ "$min_sdk" =~ ^[0-9]+$ ]] || [ "$min_sdk" -lt 21 ]; then
    echo "ERROR: $file: min_sdk must be 21 or higher"
    errors=$((errors + 1))
  fi
done

echo "Checked ${#manifests[@]} manifest(s), found ${errors} error(s)."
[ "$errors" -eq 0 ]
