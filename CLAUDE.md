# Coverchy: context for fixing issues

Coverchy (`io.github.ccasti10.coverchy`) is an Omarchy / Quickshell **service plugin**: a
persistent desktop widget (its own Wayland layer-shell window) that shows the
current MPRIS track's cover art with media controls. It is inspired by the
macOS app Sleeve. Language of the UI: Spanish. Code and comments: English.

## When an issue arrives

1. Read the issue's **diagnostics block** (output of `tools/diagnose.sh`, or the
   "Informar issue" button in the settings window, section *Ayuda*). It has the version, the
   user's `settings.json`, tool versions, running MPRIS players and log lines.
2. Reproduce with the same `settings.json` (see "Verifying" below).
3. Fix the smallest thing that explains the report. Add or extend a test in
   `test/` when the bug is in `MprisPlayerModel.js`.
4. Verify in the real shell (screenshot), run the tests, update `README.md` and
   `CHANGELOG.md`, bump `manifest.json` `version` for user-visible changes.
5. Commit with a message that says what changed and why.

## File map

| File | Role |
|---|---|
| `manifest.json` | Plugin metadata, `kinds: ["service"]`, entry point `Coverchy.qml` |
| `Coverchy.qml` | The service. MPRIS player selection, config load/save, the three windows (widget, settings window, click-outside catcher) |
| `MprisPlayerModel.js` | Pure logic (no Quickshell types): `defaultConfig`, `parseConfig`, player selection, art URL sanitizing, screen picking, fullscreen check, player window lookup, shortcut validation (`sanitizeKeyCombo`, `shortcutProblem`) and the Hyprland sync script (`shortcutSyncScript`). Tested with Node |
| `VinylTheme.qml` | Theme `vinyl`: sleeve + record peeking out of its right side |
| `VinylUpTheme.qml` | Theme `vinyl-up`: record rising out of the sleeve's top, art as label with a plain spindle (the green ring was removed in 2.0) |
| `VinylDiscTheme.qml` | Theme `vinyl-disc`: record only |
| `CoverTheme.qml` | Theme `cover`: cover art only |
| `CdTheme.qml` | Theme `cd`: compact disc printed with the art (static) |
| `CassetteTheme.qml` | Theme `cassette`: classic cassette, art on the paper label, reels spin |
| `TurntableTheme.qml` | Theme `turntable`: record on a wood turntable, art as the center label, tonearm angle from `position / length` (rest 0°, outer groove 30°, inner 48°) |
| `PolaroidTheme.qml` | Theme `polaroid`: tilted instant photo, title / artist / progress written in the margin (no `TrackInfo`), develop effect on new art |
| `GlassTheme.qml` | Theme `glass`: horizontal card on the blurred art (a 48 px `SizedImage` blurred by `MultiEffect`), art 0.8 × `discSize`, text column 1.5 × `discSize` (min 200), white `trackInfoInk`, `Controls` with `alwaysShown` |
| `TrackInfo.qml` | Title, artist and seekable progress bar under the art, shared by all themes; a theme may define `trackInfoWidth` / `trackInfoInk` (read live; default `discSize` / `inkColor`) |
| `Controls.qml` | Prev / play-pause / next row of round buttons (play filled with `Color.accent`), shared by all themes; the square-cover themes place it at the bottom of the cover over a gradient, the others centered |
| `VolumeControl.qml` | Speaker icon + slider for the player's MPRIS volume, shared by all themes |
| `SettingsPanel.qml` | Right-click settings window: section sidebar and cards built from inline `Card` (flat section) / `Segmented` / `Tile` / `SliderRow` / `SwitchRow` / `Chip` components drawn like mockup A (`docs/superpowers/specs/2026-12-11-controls-redesign-design.md`); not the shell kit, whose monospace theme font and bordered chips the user rejected (pure view; emits `changed(key, value)`) |
| `~/.config/omarchy/coverchy.json` | User config (outside the repo and the plugin folder), watched live and rewritten by the settings window. Older `settings.json` in the plugin folder is migrated (valid settings only) on a start without `coverchy.json`, never after a later delete or a read error; a broken file keeps the settings in use and is copied to `coverchy.json.broken` |
| `tools/diagnose.sh` | Prints the Markdown diagnostics report for issues |
| `test/mpris-player-model.test.js` | Node tests for `MprisPlayerModel.js` |

## Theme contract

Every theme is an `Item` loaded by `Coverchy.qml` through a `Loader`
(`themeFile` picks the file from `config.theme`). It must expose:

- inputs: `title artist album artUrl playing canNext canPrev position length
  canSeek volume volumeSupported textAlign fontFamily fontSize showProgress discSize accentColor (`Color.accent`)
  shadowStrength` (0 none, 0.5, 1 = the theme's own shadow, 1.6; multiplies its shadow opacity)
- signals: `playPauseRequested nextRequested previousRequested settingsRequested
  seekRequested(real) volumeRequested(real) openPlayerRequested`
- `readonly property Item inputItem` (the window's input mask: only this area
  takes clicks, the transparent padding is click-through)
- `implicitWidth` / `implicitHeight` (the window sizes itself from them)
- `inkColor` (text color, read by `TrackInfo.qml`): a plain `property`, bound
  by `Coverchy.qml` to `Commons.Color.foreground`. The palette is always Omarchy's (no
  `colorMode`, no `accentColor` key). The record, sleeve and placeholder glyph keep a fixed
  `#f5ead6`: they are dark whatever the palette.

The shared parts take the theme itself and read the contract from it, so a
theme passes one object instead of binding each property:

```qml
Loader { Component.onCompleted: setSource(Qt.resolvedUrl("TrackInfo.qml"), { theme: root }) }
Loader { Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: sleeveHover }) }
```

`setSource` with initial properties (not `source:` plus `Binding`) so `theme`
is set before the loaded file's bindings first run.

`discSize` is the side of the square cover (or the record's diameter for
`vinyl-disc`). `size` in settings is `s|m|l|xl` = 100/143/200/229 px (2.0; 1.x had 140/200/280/320) or 64-320.

To add a theme: copy the closest existing theme file, add its id to
`VALID_THEMES` in `MprisPlayerModel.js`, to `themeFile` in `Coverchy.qml`, to
the theme tiles in `SettingsPanel.qml` (with a `ThemeIcon` drawing), add a test and document it.

## Config keys (`coverchy.json`)

`layer` (overlay|background), `corner`, `margin`, `monitor` (name, `focused` = Hyprland's
focused monitor, frozen while the settings window is open, or `""` = first), `avoidBar`
(bool; `ExclusionMode.Normal` vs `Ignore`, so the compositor clears the bar),
`hideInFullscreen` (bool, overlay only; `isFullscreenOnScreen` ports Omarchy's
`BarModel.fullscreenOn`, fed by Hyprland raw events), `size`
(s|m|l|xl or 64-320, clamped), `theme`, `textAlign` (left|center|right), `fontFamily`,
`fontSize` (8-32, 0 = default), `showProgress`, `shadow`
(none|subtle|regular|deep), `dimWhenPaused` (bool; `Coverchy.qml` fades the
whole theme Loader, not the theme), `shortcuts` (object: IPC method → combo,
recorded in the settings window's *Atajos* and bound at runtime with
`hyprctl eval`). Invalid values fall back to the
defaults in `parseConfig`; never trust the file's content.

## IPC

`ShellIpc { target: "coverchy" }` in `Coverchy.qml`; call it with
`omarchy-shell coverchy <method>` (`qs ipc` needs `-p $OMARCHY_PATH/shell`).
Functions need typed returns (`function toggle(): string`). `hiddenByUser` is
session-only. `openPlayer` focuses the player's window found by
`findPlayerWindowAddress` (address validated as hex before it goes into the
Lua dispatch). A `Hyprland.dispatch` fired in the first seconds after a shell
restart can be lost, so test dispatches through IPC, not a startup timer.
`saveSetting` copies the whole config, so any new key survives
saves from the settings window. `shortcuts` are bound at runtime through
`hyprctl eval` with the Lua from `shortcutSyncScript`: `hl.bind` +
`hl.dsp.exec_cmd("omarchy-shell coverchy <method>")`, description
`Coverchy: <action>`, the handles kept in Hyprland's Lua state
(`coverchy_binds`) and removed with `handle:remove()`. Never `hl.unbind`: it
removes *every* bind of the combo. Hyprland's Lua state and its binds outlive
a shell restart and are both dropped by `hyprctl reload`, so each sync (config
load and change, `configreloaded`) is idempotent. `hyprctl eval` prints only
`ok` for a `return`; report failures with `error()`. The combo goes into Lua
code, so `sanitizeKeyCombo` is the trust boundary. Recording puts Hyprland in
the empty submap `coverchy-record` (only Escape: reset + `cancelRecording`),
so taken combos reach the window and `shortcutProblem` refuses them; Coverchy
leaves it on save, cancel, close, lock and after 15 s. Hyprland 0.57.2 tells
`m` from `M` apart and cannot bind `[` / `]` by name.

## Gotchas (learned the hard way)

- **No implicit QML types between files** of a third-party plugin: use
  `Loader { source: Qt.resolvedUrl("File.qml") }` + `Binding` + `Connections`.
- **Do not name a property `layer`** on an `Item` (clashes with the FINAL
  `Item.layer`). The settings window uses `layerMode`.
- **Code changes need `omarchy restart shell`.** `rescanPlugins` does not reload
  code of a service plugin that already loaded once. Editing `settings.json`
  does apply live.
- **`WlrLayershell.layer` cannot be re-bound live.** `Coverchy.qml` hides the
  panel for one beat (`layerRebuild`) so a new surface is created on the new layer.
- **Input mask:** `mask: Region { item: inputItem }` must point at the real
  content item, not the Loader that fills the window, or the corner is dead.
- **MprisPlayer.position is not pushed.** A 1 s timer calls `positionChanged()`
  while playing (the time shown has 1 s resolution).
- **Player selection is sticky** (`stickyKey` by `dbusName`) so play/pause does
  not jump to another paused player.
- **`data:` cover URIs are rejected** by `sanitizeArtUrl` by design (only
  `file://` and `https://`). mpv-mpris therefore shows no cover.
- **Hover over buttons:** use `HoverHandler`, not a `MouseArea`, so hover stays
  true while the pointer is over child buttons.
- **Artwork goes through `SizedImage`** (`import qs.Ui`), never a plain
  `Image`: it bounds the decode to the drawn size (marketplace review requirement).
- **MultiEffect masks** need the mask item to have `layer.enabled: true`, and a
  blur with a mask needs `autoPaddingEnabled: false` or it paints past the mask.
- **`setSource` initial properties are values, not bindings:** passing
  `{ x: root.something }` freezes it at the theme's defaults (`discSize` 200)
  before `Coverchy.qml` binds the real size. Put such values on the theme and
  read them live from the shared part (`trackInfoWidth`).
- **Never write inside the plugin folder at runtime.** The shell watches it
  with `inotifywait` and reloads the whole plugin on any write (only `.git`
  and `__pycache__` are ignored), which closes the settings window. That is why
  the config lives in `~/.config/omarchy/coverchy.json`.
- **Never write bare `Color`:** Qt 6.12 (Omarchy 4.5 / 4.6+) has its own
  QtQuick `Color` that can shadow Omarchy's singleton, and the Plugin
  Marketplace check rejects it. Add `import qs.Commons as Commons` next to
  `import qs.Commons` and write `Commons.Color.*`, as the shell's own files do.
- **`tools/diagnose.sh` reads only `journalctl -t omarchy-shell`** and writes
  `$HOME` as `~`: other programs' journal lines can mention coverchy in a
  command line full of private paths.
- The settings window is a separate, centered overlay window and a transparent top-layer
  window catches clicks outside it to close it.

## Where things live

The source repo is `~/Developer/02-myprojects/omarchy/coverchy`. The shell loads
a runtime copy from `~/.config/omarchy/plugins/io.github.ccasti10.coverchy/`
(QML and JS only, no docs, tests or `.git`), which `tools/deploy.sh` rebuilds.
Never edit the copy: the next deploy overwrites it. `deploy.sh` refuses a
destination that is not empty and has no Coverchy `manifest.json` (a typo such as
`~` would lose files to `--delete`) or a git checkout, and keeps the destination's permissions. The user's configuration is
not there but in `~/.config/omarchy/coverchy.json`. If the repo is
cloned straight into the plugin folder (as `omarchy plugin add` does), skip the
deploy and just run `omarchy restart shell`.

## Verifying a change

```sh
node test/mpris-player-model.test.js        # logic tests
tools/deploy.sh                             # copy runtime files to the plugin folder + restart the shell
journalctl --user --since "-20s" --no-pager | grep -i "coverchy\|Theme.qml\|SettingsPanel"
grim /tmp/shot.png                          # screenshot, then crop the bottom-right
```

Move the cursor to test hover (a few small steps are needed for the shell to
see the motion): `hyprctl dispatch "hl.dsp.cursor.move({x=3290,y=1250})"`.
Clicks and drags cannot be synthesized with the repo's own tools: the user
tests them, or a local uinput virtual mouse does if one is available (it is
not part of the repo).
To show a section without clicks, set `settingsOpen` to `true` in the deployed
`Coverchy.qml` (and `section` in `SettingsPanel.qml`), restart the shell,
capture the window, then run `tools/deploy.sh` to put the real files back.

Do not commit the user's own `settings.json` changes together with code.

## Known open issue

The record can look partly transparent when a window is behind it; undiagnosed
(maybe Hyprland's layer-surface fade). A `layer_rule` with `no_anim` for the
namespace `coverchy` in the user's Hyprland config is the first thing to try
(README *Troubleshooting*; `tools/diagnose.sh` lists the user's layer rules).
