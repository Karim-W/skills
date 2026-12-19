#!/usr/bin/env bash
# Copies a repo's code into <dest> for a reviewer with no context.
# Copies: plain files git tracks, plus new files git doesn't ignore.
# Leaves out: ignored files, whole nested repos and submodules, symlinks,
# .env* (but keeps *.example), and every CLAUDE.md, CLAUDE.local.md,
# AGENTS.md and .claude/ folder at any depth. Clears .senior-review/,
# the folder reserved for reviewer instructions.
# <dest> becomes its own git repo, so nothing reaches the original project.
# The caller deletes <dest> when done.
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: blind-copy.sh <repo> <dest>" >&2
  exit 2
fi
repo=$1
dest=$2
mkdir -p "$dest"
[ -d "$dest" ] && [ -n "$(cd "$dest" && pwd)" ] && [ "$(cd "$dest" && pwd)" != "/" ]

cd "$repo"
git ls-files -co --exclude-standard -z \
  | while IFS= read -r -d '' f; do [ -f "$f" ] && [ ! -L "$f" ] && printf '%s\0' "$f"; done \
  | tar --null -T - -cf - | tar -xf - -C "$dest"

find "$dest" -type d -name .claude -prune -exec rm -rf {} +
find "$dest" \( -name CLAUDE.md -o -name CLAUDE.local.md -o -name AGENTS.md \) -type f -delete
find "$dest" -name '.env*' ! -name '*.example' -type f -delete
rm -rf "$dest/.senior-review"
git -C "$dest" init -q
