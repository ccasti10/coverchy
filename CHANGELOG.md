# Changelog

## 2.0.2

- Works with Omarchy 4.5 / 4.6+ (Qt 6.12), where QtQuick's own `Color` type
  shadows the shell's: every theme color now reads `Commons.Color` (with
  `import qs.Commons as Commons`), so the accent, text and settings window
  colors no longer depend on which `Color` wins. Passes the Plugin
  Marketplace compatibility check.

## 2.0.1

- *Informar issue* no longer copies log lines from other programs that
  mention Coverchy (a terminal's command line, for example): only the shell's
  own lines. Your home folder is written as `~`, and only the known keys of
  `coverchy.json` with values Coverchy accepts are included (for shortcuts,
  only which actions have one), comments in your layer rules are left out,
  and the last commit is shown only for the plugin's own checkout (never a
  dotfiles repository around it). The button no longer says "copied" when
  the report failed.
- A broken `coverchy.json` (a typo while editing it) no longer replaces the
  settings in use; on start it gives the defaults. Its text is saved to
  `coverchy.json.broken` before a change from the settings window overwrites
  it. Deleting `coverchy.json`, or a file Coverchy cannot read, no longer
  brings back the settings of a `settings.json` from 1.2; that migration now
  runs only on a start without `coverchy.json`, and copies only valid
  settings. When a setting cannot be saved (permissions), the widget shows
  what the file really holds instead of the unsaved value.
- A `size` of `"constructor"` or `"__proto__"`, or a shortcut that is not a
  string, in a hand-edited `coverchy.json` no longer stops the widget from
  loading: they fall back to the defaults.
- If Hyprland refuses a new shortcut, the previous one keeps working.
- No more "Binding loop" warning from the sliders in the settings window.
- `tools/deploy.sh` fails with the restart's exit code when
  `omarchy restart shell` fails, instead of reporting success. It refuses a
  destination that is not empty and is not a Coverchy deploy (a typo such as
  `~` used to delete its QML/JS files and make it readable by others) or a
  git checkout (a clone or worktree), and it keeps the destination's
  permissions.

## 2.0.0

**Breaking:** the colors always follow the Omarchy theme, so `colorMode` and
`accentColor` are no longer read (they are dropped from `coverchy.json` on the
next save).

- Three new themes: *Tocadiscos* (`turntable`: the record spins on a wood
  turntable with the cover as its label, and the tonearm moves across the
  record with the track's progress), *Polaroid* (`polaroid`: the cover as a
  tilted instant photo, title and artist written in its margin, a new track
  develops from grey to color) and *Cristal* (`glass`: a horizontal card on the
  blurred cover, with the controls always shown).
- Sizes start smaller: *S* is 100 px and *M*, *L*, *XL* keep the old
  proportions (143, 200 and 229 px; they were 140/200/280/320). The default is
  still *M*. A size saved as a number of pixels is unchanged.
- *Vinilo arriba* no longer draws a green ring on the record's label: the
  whole cover shows, with a small light spindle.
- New screenshots and preview.
- The widget no longer sits under Omarchy's bar: it stays clear of any panel
  that reserves screen space (`avoidBar`, on by default; `false` restores the
  old behavior).
- `"monitor": "focused"` follows the monitor that has Hyprland's focus. It
  stays put while the settings window is open.
- On the overlay layer the widget hides while a fullscreen window covers its
  screen, so it no longer shows over games and videos (`hideInFullscreen`, on
  by default; maximized windows do not count).
- Locking the session closes the settings window, so it is not left open
  after unlocking, and it cannot be opened while the session is locked.
- Keyboard shortcuts: `omarchy-shell coverchy <method>` shows or hides the
  widget, opens the settings, switches layer or theme and controls playback.
  See *Keyboard shortcuts* in the README.
- Clicking the title brings the player's window to the front even when it is
  on another workspace or ignores the MPRIS *Raise* request: Coverchy finds
  the window in Hyprland by the player's name and focuses it. Also available
  as `omarchy-shell coverchy openPlayer`.
- Coverchy always uses the current Omarchy theme's colors: the text, the
  *cassette* stripe and the settings window follow it and change with it. The
  warm Sleeve palette and the stripe color setting (`accentColor`) are gone.
- Settings window: *Posición* gets the margin (with the Omarchy gap as a
  shortcut), and a new section *Pantalla* holds the monitor (first screen, the
  one with Hyprland's focus, or a named screen) and the switches to keep off
  Omarchy's bar and hide in fullscreen. No section needs scrolling.
- New section *Atajos*: record a keyboard shortcut for each action (show or hide,
  settings, playback, bring the player, next theme, layer) and Coverchy binds it
  in Hyprland at once. Nothing is bound by default. While recording, Hyprland's
  own shortcuts pause, so a combination that is already taken is shown in red
  with what uses it and is never saved or replaced. Esc cancels (and always
  gives Hyprland its shortcuts back), as does 15 s without a valid combination.
  Removing a Coverchy shortcut leaves any other binding of the same
  combination alone.
- Saving from the settings window keeps keys it does not show (such as
  `avoidBar` and `hideInFullscreen`) instead of resetting them.
- New look. In the widget, play / pause is a round button filled with the
  theme's accent, previous and next get a ringed circle on hover, and on the
  square covers the controls sit at the bottom over a gradient, with the
  volume under them. The settings window has flat sections with small caps
  titles, segmented pickers with the choice in the accent, and switches on
  the right.
- `tools/diagnose.sh` (and *Informar issue*) also reports your Hyprland layer
  rules, Coverchy's shortcuts and the current submap. The README has a
  *Troubleshooting* section (transparent record, shortcuts stuck in recording).

## 1.3.0

- New settings window in the style of Sleeve's preferences: a section sidebar
  (Tema, Carátula, Texto, Posición, Ayuda), titled cards, tiles with icons, a
  font size slider and a switch for the progress bar. Same options as before.
- Changing a setting no longer closes the settings window. The configuration
  moved to `~/.config/omarchy/coverchy.json`: writing it inside the plugin
  folder made the shell reload the whole plugin. An existing `settings.json`
  is copied over the first time.
- The settings window is tall enough for every section, scrolls only when it
  has to (so a click with a tiny drag is not lost), the font size slider keeps
  its drag, and the font list opens on the font in use.
- *Carátula* section: a size slider (64-320 px) next to S/M/L/XL, four shadow
  levels (`shadow`) and *Atenuar al pausar* (`dimWhenPaused`). XL is now
  320 px (was 360); numeric sizes outside 64-320 are clamped instead of
  ignored. On small artwork the controls shrink and the volume bar hides.
- Quick clicks in the settings window no longer get lost: a change applies to
  the widget right away instead of waiting for the file watcher, which could
  miss the last write and leave the widget on an older value.

## 1.2.0

- Internal: the title / artist / progress bar block is one shared file
  (`TrackInfo.qml`), and `Controls.qml` / `VolumeControl.qml` read the theme
  directly. About 1000 duplicated lines removed from the six themes; no
  visible change.
- The record and cassette reels spin with a pausable `NumberAnimation`
  (vsync-paced, no JavaScript per frame) instead of a 16 ms timer.
- Slower spin: one turn every 5 s (was 1.8 s) for the records and the
  cassette reels.
- The playback position is polled once a second instead of twice (the time
  shown has 1 s resolution).
- `tools/diagnose.sh` now includes log lines from every Coverchy file (the CD
  and cassette themes were missing).

## 1.1.1

- Cover art is now decoded at the size it is drawn (Omarchy's `SizedImage`)
  instead of at the file's full resolution, so a large cover no longer holds a
  full-size bitmap in the shell's memory. Requested in the marketplace review.

## 1.1.0

- New themes `cd` (a still compact disc printed with the cover art) and `cassette`
  (a classic cassette: the art on its paper label, a tape window whose reels
  turn and whose tape pack follows the song's progress).
- New setting `accentColor` (with a color picker in the settings card, shown for
  the cassette theme) for the cassette's label stripe.

## 1.0.0

First public release. Everything from the development versions below, plus:

- Published on GitHub with README, screenshots, license, issue templates and CI.
- Plugin id is now `io.github.ccasti10.coverchy`.
- `settings.json` is no longer versioned (see `settings.example.json`); the plugin works without it.

## 0.2.0

- Themes: `vinyl` (square sleeve with the record peeking out of the right),
  `vinyl-up`, `vinyl-disc` and `cover`, selectable from the settings card.
- Size presets `s`, `m`, `l`, `xl`.
- Right-click settings card: theme, size, text alignment, font, font size,
  progress bar on/off, corner and layer. Closes with the X or a click outside.
- Song progress bar with elapsed/total time and click-to-seek.
- Media controls shown over the cover (or record) on hover.
- Text alignment, font family and font size options.
- Speaker icon with a volume slider (player volume) over the cover on hover.
- Left-click the title to raise the player window.
- `tools/diagnose.sh` and issue templates; `CLAUDE.md` with the project context.

## 0.1.0

- First version: persistent desktop widget with a spinning record whose label is
  the cover art, MPRIS controls, configurable corner, layer and monitor.
