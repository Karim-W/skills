#!/bin/sh
# Install agent skills from github.com/karim-w/skills.
#
#   curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- [options] [skill...]
#
# Options:
#   --project      install into ./.claude/skills (current project) instead of ~/.claude/skills
#   --dir PATH     install into PATH (any agent's skills folder)
#   --ref REF      branch or tag to install from (default: main)
#   --from PATH    install from a local copy of this repo (offline; no download)
#   --list         list available skills and exit
#   -h, --help     show this help
#
# No skill names = install all skills.

set -eu

REPO="${SKILLS_REPO:-karim-w/skills}"
REF="${SKILLS_REF:-main}"
TARGET="${HOME}/.claude/skills"
LIST=0
FROM=""
SKILLS=""

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
	cat <<'EOF'
Install agent skills from github.com/karim-w/skills.

Usage: install.sh [options] [skill...]

  --project      install into ./.claude/skills instead of ~/.claude/skills
  --dir PATH     install into PATH (any agent's skills folder)
  --ref REF      branch or tag to install from (default: main)
  --from PATH    install from a local copy of this repo (offline; no download)
  --list         list available skills and exit
  -h, --help     show this help

No skill names = install all skills.
EOF
	exit 0
}

while [ $# -gt 0 ]; do
	case "$1" in
	--project) TARGET="$(pwd)/.claude/skills" ;;
	--dir)
		[ $# -ge 2 ] || die "--dir needs a path"
		TARGET="$2"
		shift
		;;
	--ref)
		[ $# -ge 2 ] || die "--ref needs a branch or tag"
		REF="$2"
		shift
		;;
	--from)
		[ $# -ge 2 ] || die "--from needs a path"
		FROM="$2"
		shift
		;;
	--list) LIST=1 ;;
	-h | --help) usage ;;
	-*) die "unknown option: $1" ;;
	*) SKILLS="$SKILLS $1" ;;
	esac
	shift
done

if [ -n "$FROM" ]; then
	SRC="$FROM/skills"
	ORIGIN="$FROM"
else
	command -v curl >/dev/null 2>&1 || die "curl is required"
	command -v tar >/dev/null 2>&1 || die "tar is required"

	URL="${SKILLS_TARBALL_URL:-https://codeload.github.com/${REPO}/tar.gz/${REF}}"

	TMP="$(mktemp -d 2>/dev/null || mktemp -d -t skills)"
	trap 'rm -rf "$TMP"' EXIT INT TERM

	curl -fsSL "$URL" | tar -xz -C "$TMP" --strip-components=1 ||
		die "could not download ${REPO}@${REF}"

	SRC="$TMP/skills"
	ORIGIN="${REPO}@${REF}"
fi

[ -d "$SRC" ] || die "no skills/ folder in ${ORIGIN}"

AVAILABLE=""
for d in "$SRC"/*/; do
	[ -f "${d}SKILL.md" ] || continue
	AVAILABLE="$AVAILABLE $(basename "$d")"
done
[ -n "$AVAILABLE" ] || die "no skills found in ${ORIGIN}"

if [ "$LIST" -eq 1 ]; then
	say "Skills in ${ORIGIN}:"
	for s in $AVAILABLE; do say "  $s"; done
	exit 0
fi

[ -n "$SKILLS" ] || SKILLS="$AVAILABLE"

for s in $SKILLS; do
	[ -f "$SRC/$s/SKILL.md" ] || die "unknown skill: $s (available:$AVAILABLE)"
done

mkdir -p "$TARGET"

for s in $SKILLS; do
	rm -rf "${TARGET:?}/$s"
	cp -R "$SRC/$s" "$TARGET/$s"
	say "installed $s -> $TARGET/$s"
done
