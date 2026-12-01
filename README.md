# Coverchy

A desktop widget showing the current MPRIS track's cover art and playback
controls, inspired by Sleeve (replay.software/sleeve). Unlike a bar widget,
it lives permanently on the desktop in its own window.

## Opening the player

Left-click the song title to bring the player's window (Spotify, a browser, ...) forward. It uses the MPRIS `Raise` call, so it works for any player that supports it.

## Volume

On hover, the bottom of the cover (or record) shows a speaker icon and a slider for the *player's own* volume (MPRIS `Volume`, it does not touch the system volume). Click the speaker to mute / restore, click or drag the slider to set the level, scroll over it to nudge it. It only appears for players that expose a volume.

## Progress bar

Under the title there is a compact progress bar with elapsed/total time. Click or drag on it to seek (when the player allows seeking). It is hidden for streams without a known length.

## Reporting a problem

Open the settings card (right click) and press **Informar issue**, then paste the result in a new issue (or run `tools/diagnose.sh`). It contains the plugin version, your `settings.json`, tool versions, the MPRIS players running and recent log lines, and no track titles. `CLAUDE.md` documents the project for whoever fixes it.

## Settings

Right-click the widget to open a small settings card (size, corner, layer); it writes `settings.json` for you. You can also edit the file by hand:

Edit `settings.json` in this folder (changes apply live):

- `layer`: `"overlay"` (always on top of windows) or `"background"` (behind them, like the wallpaper).
- `corner`: `"top-left"`, `"top-right"`, `"bottom-left"`, or `"bottom-right"`.
- `margin`: pixels from the screen edge (0-200).
- `monitor`: a screen name (e.g. `"DP-2"`, from `hyprctl monitors`), or `""` for the first screen.
- `theme`: `"vinyl"` (record peeking out of the sleeve's right side, default) or `"vinyl-up"` (record rising out of the sleeve's top, album art as its label; the media controls appear over the cover on hover) `"vinyl-disc"` (only the spinning record, album art as its label), or `"cover"` (only the square cover art, no record).
- `textAlign`: `"left"`, `"center"` (default) or `"right"`: alignment of the title and artist under the cover.
- `fontFamily`: name of an installed font family for the title/artist/time (`""` = the system font). `fontSize`: title size in pixels (8-32, `0` = the shell default); the artist and time scale with it. Both are also in the settings card (clicking the "Tamaño" button resets the size to the default).
- `showProgress`: `true` (default) or `false` to hide the progress bar.
- `size`: `"s"` (140 px), `"m"` (200 px, default), `"l"` (280 px) or `"xl"` (360 px): the side of the square cover; the record peeking out scales with it. A plain number of pixels (100-400) also works.

### Clicks in overlay mode

In `overlay` mode the widget takes clicks and scroll over its own content
(the disc, the title/artist and the controls row, which stays clickable
even while the controls are faded out so that hovering can reveal them).
The transparent space beside the disc lets clicks through to the window
underneath. The widget is visible most of the time, because a *paused*
player with track info (a paused browser tab, a paused Spotify) still
counts as media. So if you want a corner that never gets in the way, put
the widget somewhere you don't click, or use `"layer": "background"`.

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
