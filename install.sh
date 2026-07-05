#!/usr/bin/env bash
# Install every skill under skills/ into the global Claude Code skills dir.
# Usage: ./install.sh [--copy | --uninstall]
#   default      symlink install (follows repo updates)
#   --copy       copy install (frozen snapshot)
#   --uninstall  remove installed skills that match names in skills/
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
DEST="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
MODE="${1:-link}"

if [ "$MODE" = "--uninstall" ]; then
  for src in "$SKILLS_SRC"/*/; do
    name=$(basename "$src")
    tgt="$DEST/$name"
    if [ -L "$tgt" ] || [ -d "$tgt" ]; then
      rm -rf "$tgt"
      echo "removed  $tgt"
    fi
  done
  exit 0
fi

mkdir -p "$DEST"
for src in "$SKILLS_SRC"/*/; do
  name=$(basename "$src")
  tgt="$DEST/$name"
  # never silently clobber a real directory the user may have edited
  if [ -e "$tgt" ] && [ ! -L "$tgt" ]; then
    backup="$tgt.bak.$(date +%Y%m%d%H%M%S)"
    mv "$tgt" "$backup"
    echo "backup   $tgt -> $backup"
  fi
  if [ "$MODE" = "--copy" ]; then
    rm -rf "$tgt"
    cp -R "${src%/}" "$tgt"
    echo "copied   $name -> $tgt"
  else
    ln -sfn "${src%/}" "$tgt"
    echo "linked   $name -> $tgt"
  fi
done
echo "done. installed to $DEST"
