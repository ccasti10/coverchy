#!/usr/bin/env bash
# Prints a Markdown diagnostics report to paste into a Coverchy issue: the
# plugin version, the known keys of your settings (coverchy.json), versions of
# the tools involved, which MPRIS players are running, your Hyprland layer
# rules, Coverchy's keyboard shortcuts and the shell's recent Coverchy log
# lines. No track titles; your home folder is written as ~. Read it before
# you post it.
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The settings as parseConfig would read them: one JSON object, only its
# keys, each with a value of the right type and, for the named ones, a value
# from the model's own lists (read from MprisPlayerModel.js, so they never
# drift). Shortcuts only say which actions have one (their combos are listed
# from Hyprland below). Free text is limited to monitor and font names.
list() { sed -n "s/^const $1 = //p" "$dir/MprisPlayerModel.js"; }
settings() {
  jq -s -r --argjson enums "{\"layer\": $(list VALID_LAYERS), \"corner\": $(list VALID_CORNERS), \"theme\": $(list VALID_THEMES),
      \"textAlign\": $(list VALID_TEXT_ALIGNS), \"shadow\": $(list VALID_SHADOWS), \"size\": [\"s\", \"m\", \"l\", \"xl\"]}" \
      --argjson actions "$(list SHORTCUT_ACTIONS)" '
    if length != 1 or (.[0] | type) != "object" then "(not one JSON object: defaults)" else .[0] as $c
    | [ ($enums | to_entries[] | .key as $k | select(.value | index($c[$k]) != null) | {($k): $c[$k]}),
        (("margin", "size", "fontSize") as $k | select($c[$k] | type == "number") | {($k): $c[$k]}),
        (("showProgress", "dimWhenPaused", "avoidBar", "hideInFullscreen") as $k | select($c[$k] | type == "boolean") | {($k): $c[$k]}),
        (("monitor", "fontFamily") as $k | select($c[$k] | type == "string") | {($k): $c[$k][:64]}) ]
    | add + { shortcuts: [$c.shortcuts | objects | to_entries[] | select((.key | IN($actions[])) and (.value | type == "string")) | .key] }
    end' "$1" 2>/dev/null || echo "(invalid JSON in $(basename "$1"): defaults)"
}

section() { printf '\n### %s\n\n```\n' "$1"; }
end() { printf '```\n'; }

{
echo "## Coverchy diagnostics"

section "Plugin"
grep -E '"(id|version)"' "$dir/manifest.json" 2>&1
# Only the plugin's own checkout: a folder inside another repo (dotfiles) would
# report that repo's last commit.
if [ "$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" = "$dir" ]; then
  git -C "$dir" log -1 --format='commit %h (%cd)' --date=short
else
  echo "(not a git checkout)"
fi
end

section "Settings (coverchy.json)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/coverchy.json"
if [ -f "$cfg" ]; then settings "$cfg"
elif [ -f "$dir/settings.json" ]; then settings "$dir/settings.json"
else echo "(no settings file: defaults)"; fi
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
  | sed "s|^$hypr/||; s/[[:space:]]*\(#\|--\).*//" | grep . || echo "(none)"
end

section "Coverchy shortcuts in Hyprland"
hyprctl binds -j 2>/dev/null \
  | jq -r '.[] | select(.description | startswith("Coverchy")) | "\(if .submap == "" then "global" else .submap end)  modmask=\(.modmask) \(.key)  \(.description)"' 2>/dev/null \
  | grep . || echo "(none)"
# "coverchy-record" here means a recording was left open: Esc in it resets it.
echo "current submap: $(hyprctl submap 2>/dev/null | head -1)"
end

section "Recent log lines"
# Only the shell's own lines: other programs (a terminal, an editor) can
# mention coverchy in a command line full of private paths.
journalctl --user -t omarchy-shell -n 1500 --no-pager 2>/dev/null \
  | grep -i "coverchy" \
  | grep -v "is outside of the config folder\|Local plugin changed" \
  | sed -E 's/^[^ ]+ [0-9]+ [0-9:]+ [^ ]+ //' \
  | tail -30 | grep . || echo "(no relevant lines)"
end
} | sed "s|$HOME|~|g"
