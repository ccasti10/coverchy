# Settings window (delivery 1 of the Sleeve-style menu)

Status: approved by the user on 2026-12-02.

## Intent

The user wants Coverchy's settings to look like the settings window of
[Sleeve](https://replay.software/sleeve) (reference screenshot supplied in the
conversation): a sidebar of sections, one card per group, tile selectors with an
icon, sliders with a numeric value and switches. Today the settings are a 280 px
single-column card of small chips.

The whole menu is delivered section by section. Each delivery ships complete,
tested and pushed to `main` before the next starts.

## Goals

- A wider window with a section sidebar and group cards.
- Reusable building blocks (tile selector, slider row, switch row, group card)
  that later deliveries only use.
- Every option that exists today stays available and keeps working live.

## Non-goals (this delivery)

- No new visual features (shadow, corners, lighting, shelf, condition,
  protection, fade). They are deliveries 2 to 7.
- No new `settings.json` keys, so `parseConfig` and its tests do not change.
- No theme thumbnails: tiles use text glyph icons, like the rest of the plugin.
- No keyboard navigation (the layer-shell window takes no keyboard focus).

## Anti-goals

- Changing the widget itself or any theme.
- Following Omarchy's shell theme in the window: it keeps the plugin's own warm
  palette so it matches the widget.

## Constraints

- Third-party plugin: no implicit QML types between files, so the building
  blocks are `component` definitions inside `SettingsPanel.qml` (as `Chip` is).
- `Coverchy.qml` stays the only writer of `settings.json`; the panel only emits
  `changed(key, value)`.
- Clicks cannot be synthesized here: the user tests clicks by hand.

## Approaches considered

1. **Reuse Omarchy's `PanelSlider` / `ToggleSwitch`.** Less code, but they take
   their colors from the shell theme, which would clash with the plugin palette.
   Rejected.
2. **One file per section loaded with `Loader`.** Clean separation, but every
   page would need its own copy of the building blocks. Rejected.
3. **Building blocks as inline components in `SettingsPanel.qml`.** One file,
   shared blocks, proven pattern in this plugin. **Chosen** (builder's call).

## Design

Window: 720 x 700 px (first 520; raised after the user found the Texto section cut off with the font list open), overlay layer, centered on the target screen (no
anchors, so it does not cover a widget in a corner). Closed with the close button
or a click outside, as today (the transparent catcher window stays).

```
┌────────────────────────────────────────────────┐
│ Coverchy                                     ✕ │
│ ┌─────────┐ ┌────────────────────────────────┐ │
│ │ Tema    │ │ ┌─ Tema ───────────────────┐   │ │
│ │ Carátula│ │ │ [vinilo][vinilo↑][disco]  │   │ │
│ │ Texto   │ │ │ [cover ][  CD   ][casete] │   │ │
│ │ Posición│ │ └──────────────────────────┘   │ │
│ │ Ayuda   │ │ ┌─ Color de la franja ─────┐   │ │
│ └─────────┘ │ │ ● ● ● ● ● ●              │   │ │
│             │ └──────────────────────────┘   │ │
└────────────────────────────────────────────────┘
```

Sections and their contents (existing options only):

| Section | Cards |
|---|---|
| Tema | Theme tiles (6); cassette stripe color (only when the cassette theme is selected) |
| Carátula | Size tiles S / M / L / XL |
| Texto | Alignment tiles; font list; font size slider (8-32, shows the value, "Por defecto" resets to 0); progress bar switch |
| Posición | Corner tiles (4); layer tiles (above windows / as wallpaper) |
| Ayuda | "Informar issue" button; plugin name |

Building blocks: `Card` (titled group), `Tile` (icon + label, selected state),
`SliderRow` (label, drag track, value box), `SwitchRow` (label + switch),
`SideItem` (sidebar entry). The sidebar selection is local state of the panel.

`Coverchy.qml` changes only the settings window: fixed size, no anchors or
margins, and the `diagnosticsCopied` / values bindings it already has.

## Left to the builder

Exact pixel sizes, glyph choices for the tiles, and the slider's drag details.
Colors reuse the panel's existing palette.

## Later deliveries (not part of this one)

2. Artwork: size slider, corner radius, shadow.
3. Lighting effect with highlight.
4. Shelf style.
5. Fade artwork when paused.
6. Condition (age, distress, blemishes): hardest, may need shaders.
7. Protection (outer / inner / both): meaning to confirm with the user first.

## Delivery 2: Carátula (done 2026-12-02)

Scope chosen by the user: size slider from 64 to 320 px, shadow, dim when
paused. Corner radius on the sleeves was dropped by the user.

- `size`: slider 64-320 next to the S/M/L/XL tiles; numbers are clamped.
  Builder's call: XL becomes 320 so every preset fits the slider.
- `shadow`: none / subtle / regular / deep. Each theme keeps the shape of its
  shadow; the level scales its opacity (0, 0.5, 1, 1.6) and deep blurs more.
  `regular` is today's look, so updating changes nothing.
- `dimWhenPaused` (default off): the widget fades to 40 % while paused and
  comes back on hover. Builder's call: the whole widget fades, not only the
  art, because it is one place (`Coverchy.qml`) for all six themes.
- Builder's call: under 150 px the controls row shrinks, under 120 px the
  volume bar hides, so 64 px stays usable.
