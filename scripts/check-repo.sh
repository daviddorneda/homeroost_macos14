#!/usr/bin/env bash
set -euo pipefail

# Refuse files that must never be in this repository. See "Never submit" in CONTRIBUTING.md.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Tracked and new files, but not ignored ones such as build/.
bad="$(git ls-files --cached --others --exclude-standard | grep -iE '\.(deb|ipa|dylib|tbd|o|a|dmg|pkg|app|i64|idb|gzf)(/|$)|decompiled|class-dump' || true)"
if [[ -n "$bad" ]]; then
  echo "These files are not allowed:" >&2
  echo "$bad" >&2
  exit 1
fi

for script in scripts/*.sh; do
  bash -n "$script"
done
echo "Repository check passed."
