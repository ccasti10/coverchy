#!/usr/bin/env bash
# Copies only what the shell needs at runtime from this repo to the folder
# Omarchy loads the plugin from (default: ~/.config/omarchy/plugins/<id>), then
# restarts the shell. Use it when the repo lives outside that folder.
# Your configuration lives outside it (~/.config/omarchy/coverchy.json); a
# settings.json left there by older versions is never touched.
# Usage: tools/deploy.sh [destination] [--no-restart]
set -euo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
id="$(jq -r .id "$src/manifest.json")"
dest="$HOME/.config/omarchy/plugins/$id"
restart=1
for arg in "$@"; do
  case "$arg" in
    --no-restart) restart=0 ;;
    *) dest="$arg" ;;
  esac
done

# Refuse to sync a folder onto itself (--delete would wipe the repo's extras).
[ "$(realpath -m "$dest")" != "$(realpath "$src")" ] || { echo "destination is the repo itself" >&2; exit 1; }
# Write only into a new or empty folder or an earlier Coverchy deploy: a typo
# (another plugin, or ~) would otherwise lose its QML/JS files to --delete.
if [ -n "$(ls -A "$dest" 2>/dev/null)" ] && [ "$(jq -r .id "$dest/manifest.json" 2>/dev/null)" != "$id" ]; then
  echo "refusing to deploy: $dest is not empty and is not a $id deploy" >&2
  exit 1
fi
# A checkout (a clone or worktree, where .git is a folder or a file) has the
# same id but holds work in progress: deploy only to plain copies.
if [ -e "$dest/.git" ]; then
  echo "refusing to deploy: $dest is a git checkout; update it with git and run omarchy restart shell" >&2
  exit 1
fi

mkdir -p "$dest/tools"
# Includes name the runtime files; everything else (docs, tests, .git, the
# destination's settings.json) is excluded, which also protects it from --delete.
# --no-perms keeps the destination's own modes (-a would copy the repo's).
rsync -a --no-perms --delete \
  --include='/manifest.json' --include='/*.qml' --include='/*.js' \
  --include='/LICENSE' --include='/settings.example.json' \
  --include='/tools/' --include='/tools/diagnose.sh' \
  --exclude='*' \
  "$src/" "$dest/"

echo "deployed $(git -C "$src" rev-parse --short HEAD 2>/dev/null || echo '?') -> $dest"
[ "$restart" = 1 ] || exit 0
rc=0
omarchy restart shell >/dev/null || rc=$?
[ "$rc" = 0 ] || { echo "files deployed, but 'omarchy restart shell' failed (exit $rc)" >&2; exit "$rc"; }
echo "shell restarted"
