#!/usr/bin/env bash
# Prints a Markdown diagnostics report to paste into a Coverchy issue.
# It never includes track titles, artists or any other personal data: only the
# plugin version, your settings (coverchy.json), versions of the tools involved, which
# MPRIS players are running, your Hyprland layer rules, Coverchy's keyboard
# shortcuts and recent Coverchy log lines.
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

section() { printf '\n### %s\n\n```\n' "$1"; }
end() { printf '```\n'; }

echo "## Coverchy diagnostics"

section "Plugin"
grep -E '"(id|version)"' "$dir/manifest.json" 2>&1
git -C "$dir" log -1 --format='commit %h %s (%cd)' --date=short 2>/dev/null || echo "(not a git checkout)"
end

section "Settings (coverchy.json)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/coverchy.json"
cat "$cfg" 2>/dev/null || cat "$dir/settings.json" 2>/dev/null || echo "(no settings file: defaults)"
end

section "System"
uname -sr
quickshell --version 2>&1 | head -1
hyprctl version 2>&1 | head -1
omarchy version 2>&1 | head -1
end

section "MPRIS players"
busctl --user list 2>/dev/null | awk '/org\.mpris\.MediaPlayer2\./ {print $1}' || true
end

section "Layer surfaces (coverchy)"
hyprctl layers 2>&1 | grep -i coverchy || echo "(none mapped)"
end

section "Hyprland layer rules (your config)"
# The first thing to look at when the record looks partly transparent.
hypr="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
grep -rnE --include='*.lua' --include='*.conf' 'layer_?rule' "$hypr" 2>/dev/null \
  | sed "s|^$hypr/||" | grep . || echo "(none)"
end

section "Coverchy shortcuts in Hyprland"
hyprctl binds -j 2>/dev/null \
  | jq -r '.[] | select(.description | startswith("Coverchy")) | "\(if .submap == "" then "global" else .submap end)  modmask=\(.modmask) \(.key)  \(.description)"' 2>/dev/null \
  | grep . || echo "(none)"
# "coverchy-record" here means a recording was left open: Esc in it resets it.
echo "current submap: $(hyprctl submap 2>/dev/null | head -1)"
end

section "Recent log lines"
journalctl --user -n 1500 --no-pager 2>/dev/null \
  | grep -i "coverchy" \
  | grep -v "is outside of the config folder\|Local plugin changed" \
  | sed -E 's/^[^ ]+ [0-9]+ [0-9:]+ [^ ]+ //' \
  | tail -30 | grep . || echo "(no relevant lines)"
end
