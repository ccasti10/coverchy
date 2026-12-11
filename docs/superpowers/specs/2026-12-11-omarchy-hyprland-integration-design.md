# Deep Omarchy & Hyprland Integration (v1.4.0)

Status: approved after review (2026-12-11). Implemented step by step, in the
order of "Delivery order" below.

## Intent

Make Coverchy feel native on an Omarchy / Hyprland desktop while keeping its
Sleeve-inspired look and its pure-logic testability. Today Coverchy can sit
under Omarchy's bar (`exclusionMode: ExclusionMode.Ignore`), always uses a
fixed monitor, stays visible over fullscreen windows, ignores
`shell.sessionLocked`, relies only on MPRIS `Raise` to open the player, and
has no IPC for Hyprland keybindings.

## Verified platform APIs

Checked against the installed shell (`/usr/share/omarchy/shell`):

- `shell.bar` (`PluginBarStateApi`) is given to every plugin, service plugins
  included: `barHidden`, `position`, `barSize`, `barSizeFor(screenName)`.
- Omarchy's bar reserves its strip with `exclusionMode: Normal` +
  `exclusiveZone`, and switches to `Ignore` while hidden.
- `shell.sessionLocked` is bound live by `shell.qml`.
- `ShellIpc` (in `qs.Commons`, already imported by Coverchy) wraps
  `IpcHandler`; only the first live handler per target answers.
- `Style.gapsOut`, `Style.cornerRadius`, `Style.duration(ms)`, `Color.foreground`,
  `Color.accent`, `Color.background`, `Color.popups.{background,text,border}`.
- `Hyprland.dispatch("hl.dsp.focus({ window = \"address:…\" })")` is the Lua
  dispatcher syntax the Dock uses.
- Hyprland 0.56 already drops top layers under a fullscreen window, but lifts
  them back on some events (see the comment in the bar's `Bar.qml`), so hiding
  in fullscreen is still needed.

## Goals

1. **Clear Omarchy's bar and follow the focused monitor.**
   - `avoidBar` (default `true`) switches the widget's `exclusionMode` from
     `Ignore` to `Normal`: the compositor then keeps it off every exclusive
     zone (Omarchy's bar, or any other panel) with no margin math in Coverchy.
     When the bar hides it drops its zone itself.
   - `monitor: "focused"` follows `Hyprland.focusedMonitor`. The followed name
     is frozen while the settings window is open, so the window does not jump
     screens under the pointer. Each focus change re-creates the surface on the
     new screen (a short flicker is accepted).
2. **Hide in fullscreen** (`hideInFullscreen`, default `true`, overlay layer
   only): a pure port of Omarchy's `BarModel.fullscreenOn`.
3. **Session lock:** close the settings window when `shell.sessionLocked`
   turns true, and ignore settings requests while locked.
4. **IPC (`ShellIpc`, target `coverchy`)** for Hyprland bindings.
5. **Open the player through Hyprland** when MPRIS `canRaise` is false.
6. **Omarchy palette, always** (decided 2026-12-11: no `colorMode`, no
   `accentColor`; first shipped as an option, then made the only palette).
7. **Settings UI** for monitor, margin and the integration switches, plus a
   section *Atajos* where the user records their own keyboard shortcuts.
8. **Diagnostics and docs**: layer rules in `tools/diagnose.sh`, bindings in
   the README.

## Deferred (not in v1.4)

- **`whenCovered` (dim/hide when a window overlaps the widget):** with tiling
  almost every window overlaps a corner, Hyprland sends no event when a
  floating window is resized, and a hidden widget cannot be hovered back.
- **`CoverTheme` corner radius from `Style.cornerRadius`:** needs a new
  `MultiEffect` mask for one mode only.
- **Computed bar margins (`effectiveMargins`):** replaced by `ExclusionMode.Normal`.

## Non-goals

- No palette choice: the colors always follow the Omarchy theme. The hover
  controls keep `#f5ead6` ink on their dark scrim.
- No layer switching on window events (a layer change rebuilds the surface).
- No bar widget kind: Coverchy stays a `"service"` plugin.
- No writes inside the plugin folder; config stays in
  `~/.config/omarchy/coverchy.json`.

---

## Configuration (`~/.config/omarchy/coverchy.json`)

| Key | Valid values | Default | Step |
|---|---|---|---|
| `monitor` | `""` (first) \| `"focused"` \| output name (max 64 chars) | `""` | 1 |
| `avoidBar` | boolean | `true` | 1 |
| `hideInFullscreen` | boolean | `true` | 2 |
| `shortcuts` | object: IPC method → key combo (`"SUPER + SHIFT + M"`) | `{}` (none) | 7 |

Invalid values fall back to the defaults in `parseConfig`.

## Pure logic (`MprisPlayerModel.js`, tested in Node)

1. `pickScreen(screens, monitorName, focusedName)`: `"focused"` matches
   `focusedName`; any other non-empty name matches itself; otherwise (or when
   nothing matches) the first screen, or `null`.
2. `isFullscreenOnScreen(toplevels, workspaceId, hasFullscreen,
   specialWorkspaceName, screen)`: same rules as `BarModel.fullscreenOn`
   (true fullscreen bit `& 2`, geometry covering the screen within 1 px).
3. `findPlayerWindowAddress(toplevels, desktopEntry, identity)`: normalizes
   names (lowercase, no `.desktop`), compares with `lastIpcObject.class` /
   `initialClass`, then title substring; returns the address or `""`.
4. `nextTheme(theme)`: the next id in `VALID_THEMES`, wrapping around.

## Service (`Coverchy.qml`)

- `import Quickshell.Hyprland`. `followedMonitor` tracks
  `Hyprland.focusedMonitor.name` except while `settingsOpen`.
- `panel.exclusionMode: root.config.avoidBar ? ExclusionMode.Normal : ExclusionMode.Ignore`.
- Fullscreen: refresh monitors/toplevels on Hyprland `rawEvent`s
  (`fullscreen`, `workspacev2`, `focusedmonv2`, `openwindow`, `closewindow`,
  `movewindowv2`), coalesced in one short timer; `panel.visible` also requires
  `!fullscreenBlocked && !hiddenByUser`.
- `openPlayer()`: focus the address from `findPlayerWindowAddress` with
  `Hyprland.dispatch` whenever a window is found (it also switches workspace,
  and many apps ignore MPRIS Raise under Wayland); `p.raise()` only when no
  window matches. `findPlayerWindowAddress` takes plain `{ address, appId,
  title }` objects built from `Hyprland.toplevels` (`wayland.appId`, so no
  `refreshToplevels` is needed).
- `ShellIpc { target: "coverchy" }` with typed functions (Quickshell requires
  them), e.g. `function toggle(): string`:

| Method | Returns | Effect |
|---|---|---|
| `toggle()` | `"shown"` \| `"hidden"` | flips `hiddenByUser` (session only) |
| `show()` / `hide()` | `"ok"` | sets `hiddenByUser` |
| `settings()` | `"open"` \| `"closed"` \| `"locked"` | toggles the settings window |
| `toggleLayer()` | new layer | saves the flipped `layer` |
| `cycleTheme()` | new theme | saves `nextTheme(config.theme)` |
| `playPause()` / `next()` / `previous()` | `"ok"` | playback |
| `openPlayer()` | `"ok"` | focuses the player's window (added in step 5) |

  The exact client command (`qs ipc call`, `qs -c … ipc call` or
  `omarchy-shell`) is checked during step 4 and documented in the README.

## Themes and settings window

- Theme contract: `inkColor` is bound by `Coverchy.qml` to `Color.foreground`;
  `accentColor` (the cassette stripe) to `Color.accent`.
- `SettingsPanel.qml` palette: `bg` `Color.popups.background`, `ink`
  `Color.popups.text`, `accent` `Color.accent`, `accentInk` `Color.background`,
  errors `Color.urgent`. Borders stay `Qt.alpha(ink, …)`, so they follow the
  ink. The *Paleta* and *Color de la franja* cards are gone.
- The record grooves, gloss and placeholder glyph keep a fixed `#f5ead6`:
  a dark theme foreground on the black record would hide them.
- Section *Posición*: Esquina, Capa and **Margen** (slider 0-200 + chip "Gap
  de Omarchy" = `Style.gapsOut`).
- New section *Pantalla* (decided 2026-12-11, so no section scrolls):
  **Monitor** (Primero, Monitor activo, each screen) and **Integración**
  (switches "Evitar la barra de Omarchy", "Ocultar en pantalla completa").
- New animations use `Style.duration(ms)`.

## User keyboard shortcuts (step 7)

Decided 2026-12-11: the user records the combos in the settings window; no
shortcut is bound by default.

- **Storage:** `shortcuts` in `coverchy.json`, one entry per action:
  `toggle`, `settings`, `playPause`, `next`, `previous`, `openPlayer`,
  `cycleTheme`, `toggleLayer`. `parseConfig` keeps only known actions whose combo passes
  `sanitizeKeyCombo`.
- **`sanitizeKeyCombo(text)`** (pure, tested): the combo goes into Lua code,
  so it is a trust boundary. Accept only `MOD + ... + KEY` with modifiers from
  `SUPER SHIFT CTRL ALT` (each once, normalized order) and one key matching
  `^[A-Za-z0-9_]{1,24}$` (letters, digits, F1-F24, XF86 names); at least one
  modifier unless the key is an XF86 key. Anything else returns `""`.
- **Applying:** one `hyprctl eval` script (`shortcutSyncScript`, argument
  array, no shell) keeps the bind handles in Hyprland's Lua state
  (`coverchy_binds[action] = hl.bind(combo, hl.dsp.exec_cmd("omarchy-shell
  coverchy <method>"), { description = "Coverchy: <action>" })`) and removes a
  bind with `handle:remove()`, which leaves other binds of the same combo
  alone (`hl.unbind("<combo>")` removes them all, so it is never used).
  Verified on Hyprland 0.57.2: the Lua state and the binds outlive a shell
  restart and are both dropped by `hyprctl reload`, so a sync on config load
  and change and on `configreloaded` is idempotent. `hyprctl eval` prints only
  `ok` for a return value; failures come back through `error()` and show in
  the window.
- **Validation while recording** (decided 2026-12-11): a combo Hyprland
  already uses would never reach the window, so recording puts Hyprland in the
  empty submap `coverchy-record`. Every key then reaches the window and
  `shortcutProblem` checks it against the global binds of `hyprctl binds -j`
  (Coverchy's other actions included, named by their label). A taken or
  modifier-less combo shows a red message and the row keeps recording: nothing
  is saved or replaced. A free combo is saved.
- **Leaving the submap:** the submap's only bind, Escape, resets it inside
  Hyprland and calls `cancelRecording`, so a dead shell cannot leave Hyprland
  without its bindings. Coverchy also resets it on save, cancel, closing the
  window, session lock and after 15 s without a valid combo.
- **Recording UI:** section *Atajos*, one row per action with the current
  combo, *Grabar* / *Cancelar* and *Quitar*. While recording the settings
  window takes the keyboard (a short `Exclusive` prime, then `OnDemand`).
- The README keeps the `bindings.lua` example as the alternative for users who
  manage their own Hyprland config.

## Delivery order

1. `avoidBar` (`ExclusionMode`) + `monitor: "focused"` (`pickScreen`, tests).
2. `hideInFullscreen` (`isFullscreenOnScreen`, tests).
3. Settings window closes on session lock.
4. `ShellIpc` (`nextTheme`, tests).
5. `openPlayer()` Hyprland fallback (`findPlayerWindowAddress`, tests).
6. Omarchy palette (made the only one in step 7).
7. Settings UI: Monitor, Margen, Integración, Atajos (`shortcuts`,
   `sanitizeKeyCombo`, `shortcutProblem`, `shortcutSyncScript`, tests).
8. `tools/diagnose.sh` layer rules, README bindings, CHANGELOG, version 1.4.0.

## Verification

- `node test/mpris-player-model.test.js`.
- `tools/deploy.sh`, then `journalctl --user` shows no Coverchy warnings.
- `hyprctl layers` shows the widget clear of the bar with `avoidBar: true`
  and under it with `false`.
- IPC calls answer; screenshots of every section; none needs scrolling.
