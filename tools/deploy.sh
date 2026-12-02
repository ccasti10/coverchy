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

mkdir -p "$dest/tools"
# Includes name the runtime files; everything else (docs, tests, .git, the
# destination's settings.json) is excluded, which also protects it from --delete.
rsync -a --delete \
  --include='/manifest.json' --include='/*.qml' --include='/*.js' \
  --include='/LICENSE' --include='/settings.example.json' \
  --include='/tools/' --include='/tools/diagnose.sh' \
  --exclude='*' \
  "$src/" "$dest/"

echo "deployed $(git -C "$src" rev-parse --short HEAD 2>/dev/null || echo '?') -> $dest"
[ "$restart" = 1 ] && omarchy restart shell >/dev/null 2>&1 && echo "shell restarted"
exit 0
