#!/bin/sh
# Tab-bar status segment: git branch (+dirty marker) of the focused pane's cwd.
dir=${HERDR_ACTIVE_PANE_CWD:-$PWD}
branch=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null ||
         git -C "$dir" rev-parse --short HEAD 2>/dev/null) || exit 0
[ -n "$branch" ] || exit 0
if [ -n "$(git -C "$dir" status --porcelain --untracked-files=no 2>/dev/null | head -n1)" ]; then
  printf ' %s*\n' "$branch"
else
  printf ' %s\n' "$branch"
fi
