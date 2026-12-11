# Three new skins: Tocadiscos, Polaroid, Cristal

Status: implemented (2026-12-11). Ships in 2.0.0 (the unreleased 1.4.0 becomes
2.0.0: the config loses `colorMode` and `accentColor`, and the UI changed).

## Intent

More looks for the desk, each a physical object or surface Coverchy does not
have yet. Mockups: `/tmp/coverchy-skins/{1-tocadiscos,2-polaroid,3-cristal}.png`
(generated 2026-12-11; the user approved all three as drawn).

## Approaches

New themes follow the existing theme contract (CLAUDE.md, *Theme contract*),
so there is one sensible way: one QML file per theme, registered like the six
current ones. A generic "skin engine" or config-driven themes were not
considered worth it for three themes.

## Shared

- Ids / files: `turntable` → `TurntableTheme.qml`, `polaroid` →
  `PolaroidTheme.qml`, `glass` → `GlassTheme.qml`. Labels in *Tema*:
  Tocadiscos, Polaroid, Cristal, each with a `ThemeIcon` drawing. The grid
  becomes 3×3.
- Registered in `VALID_THEMES` (tests), `themeFile` in `Coverchy.qml`,
  `nextTheme` follows the list.
- Artwork through `SizedImage`; `TrackInfo.qml`, `Controls.qml`,
  `VolumeControl.qml` reused (`setSource` with `theme: root`). Honor `discSize`,
  `shadowStrength`, `fontFamily`, `fontSize`, `textAlign`, `showProgress`,
  `inkColor`, `Color.accent`.

## 1 · Tocadiscos (`turntable`)

- Record of diameter `discSize` on a platter, on a dark wood plinth a bit
  larger than the platter (room for the tonearm on the right).
- The art is the record's round center label.
- Spins like the vinyl themes (same pausable spin), stops when paused.
- Tonearm pivots at the top right. Playing: its angle goes from the outer
  groove to the inner groove with `position / length` (outer when the length
  is unknown). Paused: it swings back to its rest, off the record, with a
  short animation.
- A small light next to the knob in `Color.accent`.
- Hover: controls centered on the platter, volume on the record under them
  (the plinth has no room below the platter).
- `TrackInfo` under the plinth.

## 2 · Polaroid (`polaroid`)

- White frame (`#f4f1ea`) around the square art, wider bottom margin, rotated
  −4°, a strip of translucent tape at the top, soft shadow.
- Title and artist in the bottom margin, dark ink, italic. Font: the
  configured `fontFamily`, otherwise Liberation Serif Italic (no handwriting
  font is installed; builder's call to keep it).
- Progress: a thin line in the margin, filled with the accent (no seeking).
- A new track "develops": the photo goes from grey to color in about 1 s
  (`MultiEffect` saturation).
- Hover: controls over the bottom of the photo with the gradient scrim, like
  the square-cover themes; volume under them.
- No `TrackInfo` below (the text lives in the frame).

## 3 · Cristal (`glass`)

- Horizontal card: art on the left, text and controls on the right.
- Background: the same art scaled up and blurred (decoded small through
  `SizedImage`, blurred with `MultiEffect`), darkened a little, thin
  translucent border, rounded corners.
- Size (revised after review): art side = `discSize * 0.8` (at least 64),
  text column = `discSize * 1.5` (at least 200), card height = art + 44. The
  first build (art 0.6, fixed 280 px column) left a tiny cover on small sizes.
- Title and artist with the progress (the shared `TrackInfo`, white text),
  then the controls, always visible (no hover). No volume slider (user-approved).
- Text in white on the darkened blur, whatever the palette.

## Non-goals

- No new config keys, no new settings.
- No audio-reactive effects.

## Verification

Node tests (VALID_THEMES, nextTheme), `qmllint`, screenshots of each theme
(playing, with controls forced visible), the *Tema* grid, clean journal.
