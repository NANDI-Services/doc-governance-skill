#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="doc-governance-skill"
MARKER_NAME="repo-doc-governance"
die() {
  echo "[${SKILL_NAME}] ERROR: $*" >&2
  exit 1
}

ASSUME_YES=0
for arg in "$@"; do
  case "$arg" in
    -y|--yes) ASSUME_YES=1 ;;
    -h|--help)
      echo "Usage: run from inside the target repo: uninstall.sh [--yes]"
      echo "Removes .ai/skills/$SKILL_NAME and the marked block in AGENTS.md."
      echo "Asks for confirmation when run interactively; --yes skips the prompt."
      exit 0
      ;;
    *) die "Unknown argument: $arg" ;;
  esac
done

if git_root=$(git rev-parse --show-toplevel 2>/dev/null); then
  REPO_ROOT="$git_root"
else
  REPO_ROOT="$PWD"
fi

DEST_DIR="$REPO_ROOT/.ai/skills/$SKILL_NAME"
AGENTS_FILE="$REPO_ROOT/AGENTS.md"
MARKER_START="<!-- ${MARKER_NAME}:start -->"
MARKER_END="<!-- ${MARKER_NAME}:end -->"

# True when a start marker line is never followed by an end marker line.
# remove_existing_block would then drop everything to the end of the file.
has_unterminated_block() {
  local file_path="$1"
  awk -v start="$MARKER_START" -v end="$MARKER_END" '
    $0 == start { open = 1; next }
    $0 == end && open { open = 0; next }
    END { exit open ? 0 : 1 }
  ' "$file_path"
}

remove_existing_block() {
  local file_path="$1"
  local tmp_file
  tmp_file="$(mktemp)"

  awk -v start="$MARKER_START" -v end="$MARKER_END" '
    $0 == start { in_block = 1; next }
    $0 == end { in_block = 0; next }
    !in_block { print }
  ' "$file_path" > "$tmp_file"

  mv "$tmp_file" "$file_path"
}

# Validate everything BEFORE deleting anything.
if [ -f "$AGENTS_FILE" ] && has_unterminated_block "$AGENTS_FILE"; then
  die "Found '$MARKER_START' in $AGENTS_FILE but no end marker '$MARKER_END'. Nothing was removed. Add the end marker after the block you want removed (or delete the start marker), then re-run."
fi

if [ "$ASSUME_YES" != 1 ] && [ -t 0 ]; then
  printf '[%s] This will remove %s and the marked block in %s. Continue? [y/N] ' "$SKILL_NAME" "$DEST_DIR" "$AGENTS_FILE"
  read -r reply || reply=""
  case "$reply" in
    y|Y|yes|YES) ;;
    *) echo "Aborted."; exit 1 ;;
  esac
fi

if [ -d "$DEST_DIR" ]; then
  rm -rf "$DEST_DIR" || die "Failed to remove installed skill directory: $DEST_DIR"
fi

if [ -f "$AGENTS_FILE" ] && grep -Fq "$MARKER_START" "$AGENTS_FILE"; then
  remove_existing_block "$AGENTS_FILE"
elif [ -f "$AGENTS_FILE" ]; then
  echo "[${SKILL_NAME}] Warning: markers not found in $AGENTS_FILE, block removal skipped."
fi

echo "Uninstalled $SKILL_NAME"
