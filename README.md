# Coverchy

A desktop widget for [Omarchy](https://omarchy.org) that shows the cover art of
the track that is playing, with playback controls. It lives permanently on the
desktop in its own window (not in the bar) and works with any player that speaks
MPRIS: Spotify, browsers, mpv, and so on. Inspired by
[Sleeve](https://replay.software/sleeve) for macOS.

<p align="center">
  <img src="docs/demo.webp" alt="Coverchy in use: hover controls, the nine themes and the settings window" width="720">
</p>

<p align="center">
  <img src="docs/screenshots/vinyl.png" alt="Vinilo lateral theme" height="260">
  <img src="docs/screenshots/vinyl-up.png" alt="Vinilo arriba theme" height="260">
  <img src="docs/screenshots/vinyl-disc.png" alt="Vinyl theme" height="260">
  <img src="docs/screenshots/cover.png" alt="Cover theme" height="260">
  <img src="docs/screenshots/cd.png" alt="CD theme" height="260">
  <img src="docs/screenshots/cassette.png" alt="Cassette theme" height="260">
</p>
<p align="center">
  <img src="docs/screenshots/turntable.png" alt="Tocadiscos theme" height="260">
  <img src="docs/screenshots/polaroid.png" alt="Polaroid theme" height="260">
  <img src="docs/screenshots/glass.png" alt="Cristal theme" height="180">
</p>

## Features

- **9 themes**: *Vinilo lateral* (the record peeks out of the sleeve's right
  side), *Vinilo arriba* (it rises out of the top, the cover art is its label),
  *Disco* (just the spinning record), *Carátula* (just the cover art), *CD*
  (a compact disc printed with the cover), *Casete* (a classic cassette with
  the cover on its paper label, whose reels turn), *Tocadiscos* (the record
  spins on a wood turntable and the tonearm follows the track's progress),
  *Polaroid* (the cover as a tilted instant photo with the title written in its
  margin; a new track develops from grey to color) and *Cristal* (a horizontal
  card on the blurred cover, controls always shown). The records and reels turn
  slowly (one turn every 5 s) only while music plays, and a pause keeps their
  position.
- **Hover controls** over the cover: round previous / next buttons and a
  play/pause button in the Omarchy accent, plus a speaker icon and slider for
  the player's own volume.
- **Progress bar** with elapsed/total time and click-to-seek (can be hidden).
- **Left-click the title** to bring the player's window forward.
- **Right-click settings window**: a
  sidebar with *Tema* (theme), *Carátula* (size S/M/L/XL or 64-320 px, shadow
  level, dim while paused), *Texto* (alignment, font, font size, progress bar
  on/off), *Posición* (screen corner, above windows or as wallpaper, margin),
  *Pantalla* (monitor, keep off Omarchy's bar, hide in fullscreen), *Atajos*
  (record keyboard shortcuts) and *Ayuda*.
  Changes apply live.
- **Report a problem** from *Ayuda*: *Informar issue* copies a diagnostics
  report ready to paste into a GitHub issue (no track titles; your home folder
  is written as `~`).
- **Light on resources**: it runs inside the shell (no extra process), decodes
  the cover at the size it is drawn, and only polls the player while it plays.

<p align="center">
  <img src="docs/screenshots/settings-card.png" alt="Settings window" height="420">
  <img src="docs/screenshots/hover.png" alt="Controls shown on hover" height="300">
</p>

## Requirements

- Omarchy with the Quickshell-based shell (`omarchy plugin` available).
- A player that exposes MPRIS. Volume control and seeking only show up when the
  player supports them.
- `wl-clipboard` for the *Informar issue* button.

## Install

```sh
omarchy plugin add https://github.com/ccasti10/coverchy.git --enable
```

Update later with `omarchy plugin update io.github.ccasti10.coverchy`. To remove it,
`omarchy plugin remove io.github.ccasti10.coverchy`.

> The interface is in Spanish.

## Usage

| Action | Result |
|---|---|
| Hover the cover | Shows the controls and the volume slider |
| Left-click the title | Brings the player's window forward |
| Click / drag the progress bar | Seeks |
| Right-click the widget | Opens the settings window |
| Click outside the window, or its ✕ | Closes it |

A paused player that still has track info (a paused browser tab, paused Spotify)
counts as media, so the widget stays visible. In *overlay* mode it only takes
clicks over its own content; the transparent space around it lets clicks through.

## Settings

Everything is available in the settings window. The values live in
`~/.config/omarchy/coverchy.json` (created on first change; see
`settings.example.json`) and are applied live when the file changes. Versions up
to 1.2 kept them in `settings.json` inside the plugin folder; its valid settings
are copied over on the first start without `coverchy.json`. If the file is
not valid JSON (a typo while editing it), Coverchy keeps the settings it was
using, or the defaults on start, and saves the broken text to
`coverchy.json.broken` before anything overwrites it.

| Key | Values | Default |
|---|---|---|
| `theme` | `"vinyl"`, `"vinyl-up"`, `"vinyl-disc"`, `"cover"`, `"cd"`, `"cassette"`, `"turntable"`, `"polaroid"`, `"glass"` | `"vinyl"` |
| `size` | `"s"` (100 px), `"m"` (143), `"l"` (200), `"xl"` (229) or a number 64-320: side of the cover | `"m"` |
| `textAlign` | `"left"`, `"center"`, `"right"` | `"center"` |
| `fontFamily` | an installed font family, `""` = the system font | `""` |
| `fontSize` | title size in px (8-32), `0` = shell default; artist and time scale with it | `0` |
| `showProgress` | `true` / `false` | `true` |
| `shadow` | `"none"`, `"subtle"`, `"regular"` or `"deep"` | `"regular"` |
| `dimWhenPaused` | `true` fades the widget while paused (full again on hover) | `false` |
| `corner` | `"top-left"`, `"top-right"`, `"bottom-left"`, `"bottom-right"` | `"bottom-right"` |
| `margin` | pixels from the screen edge (0-200) | `24` |
| `monitor` | a screen name from `hyprctl monitors`, `"focused"` = the monitor with Hyprland's focus, `""` = first screen | `""` |
| `avoidBar` | `true` keeps the widget off Omarchy's bar (and any other panel that reserves space); `false` lets it sit under it | `true` |
| `hideInFullscreen` | with `"layer": "overlay"`, `true` hides the widget while a fullscreen window covers its screen (maximized windows do not count) | `true` |
| `layer` | `"overlay"` (above windows) or `"background"` (behind them, like the wallpaper) | `"overlay"` |
| `shortcuts` | key combos recorded in the settings window (*Atajos*), one per action: `toggle`, `settings`, `playPause`, `next`, `previous`, `openPlayer`, `cycleTheme`, `toggleLayer` | `{}` (none) |

The colors always follow the current Omarchy theme (text, the *cassette*
stripe and the settings window) and change with it.

Invalid values fall back to the default. If you want a corner that is never in
the way, use `"layer": "background"` or leave a margin around the widget.

Cover art is only loaded from `file://` and `https://` URLs. Players that send
the art as a `data:` URI will show a placeholder. mpv-mpris does that for art
embedded in the file, but sends a `file://` URL when there is a `cover.jpg`
next to it.

## Keyboard shortcuts

Open the settings window (*Atajos*), press *Grabar* on an action and the
combination you want: Coverchy binds it in Hyprland at once, with the
description `Coverchy: <action>`. No shortcut is bound by default. While you
record, Hyprland's own shortcuts pause (an empty submap), so a combination that
is already taken shows in red with the binding that uses it, and nothing is
saved or replaced. Esc cancels and always restores Hyprland's shortcuts, as
does 15 s without a valid combination. A combination needs at least one
modifier and a letter, digit or `F1`-`F24`. The binds are runtime ones:
Coverchy applies them again when Hyprland reloads its config, and removing one
leaves any other binding of the same combination alone.

Coverchy also answers IPC calls, so you can bind keys to it yourself in
`~/.config/hypr/bindings.lua` instead (then leave those actions empty in
*Atajos*; a combination you bind there is refused in *Atajos* as taken):

```lua
o.bind("SUPER + SHIFT + M", "Coverchy: show/hide", "omarchy-shell coverchy toggle")
o.bind("SUPER + SHIFT + ALT + M", "Coverchy: settings", "omarchy-shell coverchy settings")
```

| Method | Effect |
|---|---|
| `toggle`, `show`, `hide` | show or hide the widget until the shell restarts (not saved) |
| `settings` | open or close the settings window |
| `toggleLayer` | switch between `overlay` and `background` (saved) |
| `cycleTheme` | switch to the next theme (saved) |
| `playPause`, `next`, `previous` | control the player |
| `openPlayer` | bring the player's window to the front (same as clicking the title) |
| `cancelRecording` | stop recording a shortcut (Esc calls it while recording) |

## Troubleshooting

- **The record looks partly transparent over a window.** Hyprland's fade on
  layer surfaces is the first suspect. Add to `~/.config/hypr/looknfeel.lua`:

  ```lua
  hl.layer_rule({ match = { namespace = "^coverchy" }, no_anim = true, animation = "none" })
  ```

- **Hyprland's shortcuts stopped working.** A shortcut recording was left
  open: press Esc, or run `hyprctl dispatch 'hl.dsp.submap("reset")'`. `tools/diagnose.sh`
  shows the current submap.

## Reporting a problem

Right-click the widget and press **Informar issue**, then paste the result into a
[new issue](../../issues/new/choose). You can also run `tools/diagnose.sh`.

The report has the plugin and tool versions, your settings as Coverchy reads
them (a key or a value Coverchy would not accept is left out; for shortcuts,
only which actions have one), the running MPRIS players,
your Hyprland layer rules without their comments, Coverchy's shortcuts as
Hyprland has them and the shell's recent Coverchy log lines (lines from other
programs are left out). It has no track titles, and your home folder is
written as `~`. It only goes to the clipboard, so read it before you post it
(a clipboard history such as `cliphist` keeps a copy).

## Development

Ideas and fixes are welcome: open an issue, or fork and send a pull request
(see `CONTRIBUTING.md`). `CLAUDE.md` documents the architecture, the gotchas and
the theme contract, including how to add a theme: each theme draws its own art
and loads the shared title/progress (`TrackInfo.qml`), controls
(`Controls.qml`) and volume (`VolumeControl.qml`). Changes per version are in
`CHANGELOG.md`. Tests:

```sh
node test/mpris-player-model.test.js
```

After changing code, run `omarchy restart shell` (editing `coverchy.json` applies
live). If your clone is not inside the plugin folder, `tools/deploy.sh` copies the
runtime files there and restarts the shell for you.

## License

[MIT](LICENSE)
