# Controls redesign: native Omarchy (direction A)

Status: implemented (2026-12-11). Mockups compared: A native Omarchy, B Sleeve
glass, C refined minimal; the user picked A for both the widget and the
settings window.

**Revision after the first build:** built from the shell kit, the window took
the theme's monospace font, bordered chips and square corners and no longer
looked like mockup A; the user rejected it. The final build draws mockup A
with Coverchy's own components (system sans font, `Segmented` pickers with an
accent-filled choice, right-aligned switches, small caps section titles and
separators). The "Settings window" section below describes the rejected
first build; the widget section stands, plus: on the square-cover themes
(vinyl, vinyl-up, cover) the controls sit at the bottom of the cover over a
gradient, previous / next show their circle and accent ring only on hover.

## Intent

Coverchy already takes every color from the Omarchy theme. Its controls should
also look like Omarchy's own panels, and change with the theme's control
tokens (`[controls]` in `shell.toml`), without Coverchy keeping its own
widget kit.

## Widget

Only the shared parts change; the six themes keep loading `Controls.qml`
(centered on the cover) and `VolumeControl.qml` (bottom of the cover) over
their dark hover scrim.

- `Controls.qml`: previous / next are 36 px round buttons, a soft light fill
  on hover, 35 % opacity when disabled. Play / pause is a 48 px circle filled
  with `Color.accent`, glyph in `Color.background`, slightly larger on hover.
  The light glyphs keep `#f5ead6`: they sit on the dark scrim.
- `VolumeControl.qml`: a 4 px track with a knob, light fill on a translucent
  track (the `PanelSlider` look).
- `TrackInfo.qml` progress bar: 4 px, filled with the accent, knob on hover
  or drag.

## Settings window (`SettingsPanel.qml`)

`import qs.Ui` and the shell kit replace the inline `Card`, `Tile`,
`SliderRow`, `SwitchRow`, `Chip` and `SideItem` components.

- Pages are flat lists: `PanelSectionHeader`, the control, `PanelSeparator`.
- Picks (size, shadow, alignment, corner, layer, monitor): `ButtonGroup`.
- Switches (dim while paused, progress bar, avoid the bar, hide in
  fullscreen): `Toggle`, with a description where it helps.
- Sliders (pixels, font size, margin): `PanelSlider`, with the value next to
  it.
- Buttons (Omarchy gap, default font size, report issue, record, remove):
  bordered `Button`.
- Font: `SearchableDropdown` instead of the home-made list (falls back to
  `Dropdown` if its popup does not work in the overlay layer window).
- Sidebar and the *Atajos* rows: `Button` (`selected` for the current section).
- *Estilo* keeps its drawn theme tiles (previews a text `ButtonGroup` cannot
  show), restyled with `Style` state colors.

## Non-goals

- No change to the themes, the config or the JS logic.
- No new settings.

## Verification

Screenshots of every settings section and of the widget on hover, `qmllint`,
no Coverchy warnings in the journal, Node tests still green.
