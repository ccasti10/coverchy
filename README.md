# Coverchy

A desktop widget showing the current MPRIS track's cover art and playback
controls, inspired by Sleeve (replay.software/sleeve). Unlike a bar widget,
it lives permanently on the desktop in its own window.

## Settings

Edit `settings.json` in this folder (changes apply live):

- `layer`: `"overlay"` (always on top of windows) or `"background"` (behind them, like the wallpaper).
- `corner`: `"top-left"`, `"top-right"`, `"bottom-left"`, or `"bottom-right"`.
- `margin`: pixels from the screen edge (0-200).
- `monitor`: a screen name (e.g. `"DP-2"`, from `hyprctl monitors`), or `""` for the first screen.
- `size`: the disc diameter in pixels (100-400).

## Themes

Only one theme exists today: **Vinilo** (`VinylTheme.qml`), a spinning
record. More themes are planned (Glass, Minimal, Aluminio, Caoba, Arce,
Spotlight) but not implemented yet.

To add a new theme later: create `<Name>Theme.qml` next to `VinylTheme.qml`
with the same properties (`title`, `artist`, `album`, `artUrl`, `playing`,
`canNext`, `canPrev`, `discSize`) and signals (`playPauseRequested()`,
`nextRequested()`, `previousRequested()`), then swap which theme
`Coverchy.qml` instantiates (or add a `theme` setting + a small loader, once
there's more than one to choose between).
