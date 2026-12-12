// test/mpris-player-model.test.js
const assert = require("assert")
const Model = require("../MprisPlayerModel.js")

function run(name, fn) {
  fn()
  console.log("ok - " + name)
}

run("defaultConfig returns the expected shape", () => {
  const cfg = Model.defaultConfig()
  assert.deepStrictEqual(cfg, {
    layer: "overlay",
    corner: "bottom-right",
    margin: 24,
    monitor: "",
    size: 143,
    theme: "vinyl",
    textAlign: "center",
    fontFamily: "",
    fontSize: 0,
    showProgress: true,
    shadow: "regular",
    dimWhenPaused: false,
    avoidBar: true,
    hideInFullscreen: true,
    shortcuts: {}
  })
})

run("parseConfig falls back to defaults on invalid JSON", () => {
  const cfg = Model.parseConfig("{not json")
  assert.deepStrictEqual(cfg, Model.defaultConfig())
})

run("parseConfig falls back to defaults on empty input", () => {
  assert.deepStrictEqual(Model.parseConfig(""), Model.defaultConfig())
  assert.deepStrictEqual(Model.parseConfig(undefined), Model.defaultConfig())
})

run("parseConfig falls back to defaults for non-object JSON", () => {
  for (const input of ["null", "true", "42", '"vinyl"']) {
    assert.deepStrictEqual(Model.parseConfig(input), Model.defaultConfig())
  }
})

run("parseConfig ignores inherited size names and non-string shortcuts", () => {
  for (const size of ["constructor", "__proto__", "toString"]) {
    const cfg = Model.parseConfig(JSON.stringify({ size, theme: "cd" }))
    assert.strictEqual(cfg.size, 143)
    assert.strictEqual(cfg.theme, "cd")
  }
  const cfg = Model.parseConfig(JSON.stringify({ theme: "cd", shortcuts: { toggle: { toString: null }, next: ["SUPER + N"], playPause: "SUPER + P" } }))
  assert.deepStrictEqual(cfg.shortcuts, { playPause: "SUPER + P" })
  assert.strictEqual(cfg.theme, "cd")
})

run("isConfigText tells a JSON object from a broken or other document", () => {
  assert.strictEqual(Model.isConfigText('{"theme":"cd"}'), true)
  assert.strictEqual(Model.isConfigText("{}"), true)
  for (const text of ['{"theme":"cd"', "", "null", "[1]", '"x"', '{"a":1}{"b":2}', undefined, null]) {
    assert.strictEqual(Model.isConfigText(text), false)
  }
})

run("parseConfig accepts valid overrides", () => {
  const cfg = Model.parseConfig(JSON.stringify({
    layer: "background",
    corner: "top-left",
    margin: 40,
    monitor: "DP-2",
    size: 260
  }))
  assert.strictEqual(cfg.layer, "background")
  assert.strictEqual(cfg.corner, "top-left")
  assert.strictEqual(cfg.margin, 40)
  assert.strictEqual(cfg.monitor, "DP-2")
  assert.strictEqual(cfg.size, 260)
})

run("parseConfig rejects an invalid layer and keeps the default", () => {
  const cfg = Model.parseConfig(JSON.stringify({ layer: "sideways" }))
  assert.strictEqual(cfg.layer, "overlay")
})

run("parseConfig rejects an invalid corner and keeps the default", () => {
  const cfg = Model.parseConfig(JSON.stringify({ corner: "middle" }))
  assert.strictEqual(cfg.corner, "bottom-right")
})

run("parseConfig clamps a numeric size to 64-320 and rounds it", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: 50 })).size, 64)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: 400 })).size, 320)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: 300.4 })).size, 300)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: NaN })).size, 143)
})

run("hasMetadata is true only when title or artist is present", () => {
  assert.strictEqual(Model.hasMetadata(null), false)
  assert.strictEqual(Model.hasMetadata({}), false)
  assert.strictEqual(Model.hasMetadata({ trackTitle: "" }), false)
  assert.strictEqual(Model.hasMetadata({ trackTitle: "Song" }), true)
  assert.strictEqual(Model.hasMetadata({ trackArtist: "Band" }), true)
})

run("selectActivePlayer prefers a playing player with metadata", () => {
  const paused = { trackTitle: "Paused song", isPlaying: false }
  const playing = { trackTitle: "Playing song", isPlaying: true }
  assert.strictEqual(Model.selectActivePlayer([paused, playing]), playing)
})

run("selectActivePlayer falls back to an idle player with metadata", () => {
  const paused = { trackTitle: "Paused song", isPlaying: false }
  assert.strictEqual(Model.selectActivePlayer([paused]), paused)
})

run("selectActivePlayer ignores players without metadata", () => {
  const empty = { isPlaying: true }
  const withMeta = { trackTitle: "Has title", isPlaying: false }
  assert.strictEqual(Model.selectActivePlayer([empty, withMeta]), withMeta)
})

run("selectActivePlayer returns null for an empty or missing list", () => {
  assert.strictEqual(Model.selectActivePlayer([]), null)
  assert.strictEqual(Model.selectActivePlayer(undefined), null)
})

run("sanitizeArtUrl accepts file:// and https://", () => {
  assert.strictEqual(Model.sanitizeArtUrl("file:///tmp/cover.png"), "file:///tmp/cover.png")
  assert.strictEqual(Model.sanitizeArtUrl("https://example.com/cover.jpg"), "https://example.com/cover.jpg")
})

run("sanitizeArtUrl rejects other schemes, empty, and overly long values", () => {
  assert.strictEqual(Model.sanitizeArtUrl("http://example.com/cover.jpg"), "")
  assert.strictEqual(Model.sanitizeArtUrl("data:image/png;base64,AAAA"), "")
  assert.strictEqual(Model.sanitizeArtUrl(""), "")
  assert.strictEqual(Model.sanitizeArtUrl(undefined), "")
  assert.strictEqual(Model.sanitizeArtUrl("https://" + "a".repeat(2048)), "")
})

run("pickScreen matches by name and falls back to the first screen", () => {
  const screens = [{ name: "eDP-1" }, { name: "DP-2" }]
  assert.strictEqual(Model.pickScreen(screens, "DP-2"), screens[1])
  assert.strictEqual(Model.pickScreen(screens, "nonexistent"), screens[0])
  assert.strictEqual(Model.pickScreen(screens, ""), screens[0])
})

run("pickScreen follows the focused monitor for \"focused\"", () => {
  const screens = [{ name: "eDP-1" }, { name: "DP-2" }]
  assert.strictEqual(Model.pickScreen(screens, "focused", "DP-2"), screens[1])
  assert.strictEqual(Model.pickScreen(screens, "focused", ""), screens[0])
  assert.strictEqual(Model.pickScreen(screens, "focused", "gone"), screens[0])
  assert.strictEqual(Model.pickScreen(screens, "DP-2", "eDP-1"), screens[1])
})

run("parseConfig reads avoidBar as a boolean only", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ avoidBar: false })).avoidBar, false)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ avoidBar: "no" })).avoidBar, true)
})

run("isFullscreenOnScreen detects a true fullscreen window covering the screen", () => {
  const screen = { x: 0, y: 0, width: 3440, height: 1440 }
  const win = (ws, fullscreen, at, size) => ({ workspace: ws, lastIpcObject: { fullscreen: fullscreen, at: at, size: size } })
  const ws1 = { id: 1, name: "1" }
  const full = win(ws1, 2, [0, 0], [3440, 1440])
  assert.strictEqual(Model.isFullscreenOnScreen([full], 1, true, null, screen), true)
  // maximize (bit 1) is not fullscreen
  assert.strictEqual(Model.isFullscreenOnScreen([win(ws1, 1, [0, 0], [3440, 1440])], 1, true, null, screen), false)
  // another workspace, or the workspace says it has none
  assert.strictEqual(Model.isFullscreenOnScreen([full], 2, true, null, screen), false)
  assert.strictEqual(Model.isFullscreenOnScreen([full], 1, false, null, screen), false)
  // fullscreen on another monitor does not cover this one
  assert.strictEqual(Model.isFullscreenOnScreen([full], 1, true, null, { x: 3440, y: 0, width: 1920, height: 1080 }), false)
  // 1 px rounding tolerance at fractional scales
  assert.strictEqual(Model.isFullscreenOnScreen([win(ws1, 2, [1, 1], [3438, 1438])], 1, true, null, screen), true)
  // a special workspace shown above: only its windows count
  const special = { id: -98, name: "special:scratch" }
  assert.strictEqual(Model.isFullscreenOnScreen([full], 1, true, "special:scratch", screen), false)
  assert.strictEqual(Model.isFullscreenOnScreen([win(special, 2, [0, 0], [3440, 1440])], 1, false, "special:scratch", screen), true)
  assert.strictEqual(Model.isFullscreenOnScreen(undefined, 1, true, null, screen), false)
  assert.strictEqual(Model.isFullscreenOnScreen([null, { workspace: null }, full], 1, true, null, screen), true)
  assert.strictEqual(Model.isFullscreenOnScreen([full], 1, true, null, null), false)
})

run("parseConfig reads hideInFullscreen as a boolean only", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ hideInFullscreen: false })).hideInFullscreen, false)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ hideInFullscreen: 0 })).hideInFullscreen, true)
})

run("nextTheme cycles through every theme and wraps around", () => {
  assert.strictEqual(Model.nextTheme("vinyl"), "vinyl-up")
  assert.strictEqual(Model.nextTheme("cassette"), "turntable")
  assert.strictEqual(Model.nextTheme("glass"), "vinyl")
  assert.strictEqual(Model.nextTheme("bogus"), "vinyl")
  let theme = "vinyl"
  const seen = new Set()
  for (let i = 0; i < 9; i++) { seen.add(theme); theme = Model.nextTheme(theme) }
  assert.strictEqual(seen.size, 9)
  assert.strictEqual(theme, "vinyl")
})

run("parseConfig accepts the turntable, polaroid and glass themes", () => {
  for (const t of ["turntable", "polaroid", "glass"]) assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: t })).theme, t)
})

run("findPlayerWindowAddress finds the player's Hyprland window", () => {
  const wins = [
    { address: "0x1a", appId: "kitty", title: "spotify-tui notes" },
    { address: "0x2b", appId: "Spotify", title: "Spotify Premium" },
    { address: "3c", appId: "org.mozilla.firefox", title: "YouTube" },
    { address: "0x4d", appId: "brave-browser", title: "Music" }
  ]
  // exact app id beats a title that merely mentions it
  assert.strictEqual(Model.findPlayerWindowAddress(wins, "spotify", "Spotify"), "0x2b")
  // desktop entry with .desktop, app id containing the name, 0x added
  assert.strictEqual(Model.findPlayerWindowAddress(wins, "firefox.desktop", "Mozilla Firefox"), "0x3c")
  // identity when there is no desktop entry
  assert.strictEqual(Model.findPlayerWindowAddress(wins, "", "Brave"), "0x4d")
  // title as a last resort
  assert.strictEqual(Model.findPlayerWindowAddress([{ address: "0x5e", appId: "electron", title: "Tidal - Song" }], "", "tidal"), "0x5e")
  assert.strictEqual(Model.findPlayerWindowAddress(wins, "mpv", "mpv"), "")
  assert.strictEqual(Model.findPlayerWindowAddress(wins, "", ""), "")
  assert.strictEqual(Model.findPlayerWindowAddress(undefined, "spotify", ""), "")
  assert.strictEqual(Model.findPlayerWindowAddress([{ appId: "Spotify" }, wins[1]], "spotify", ""), "0x2b")
  // an address that is not hex never reaches the dispatch
  assert.strictEqual(Model.findPlayerWindowAddress([{ address: "0x1\" })", appId: "mpv" }], "mpv", ""), "")
})

run("pickScreen returns null when there are no screens", () => {
  assert.strictEqual(Model.pickScreen([], ""), null)
  assert.strictEqual(Model.pickScreen(undefined, ""), null)
})

run("list inputs accept array-likes (QML sequence wrappers are not real Arrays)", () => {
  const screens = { length: 2, 0: { name: "eDP-1" }, 1: { name: "DP-2" } }
  assert.strictEqual(Model.pickScreen(screens, "DP-2"), screens[1])
  assert.strictEqual(Model.pickScreen(screens, ""), screens[0])
  const playing = { trackTitle: "A", isPlaying: true }
  const players = { length: 2, 0: { trackTitle: "B", isPlaying: false }, 1: playing }
  assert.strictEqual(Model.selectActivePlayer(players), playing)
  assert.strictEqual(Model.selectActivePlayer({}), null)
  assert.strictEqual(Model.pickScreen("abc", ""), null)
})

console.log("All MprisPlayerModel tests passed")

run("parseConfig maps named sizes s/m/l/xl (case-insensitive) to pixels", () => {
  // S is 100 px; M, L and XL keep the old 140/200/280/320 proportions.
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "s" })).size, 100)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "M" })).size, 143)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "l" })).size, 200)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: " XL " })).size, 229)
})

run("parseConfig ignores an unknown named size", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "huge" })).size, 143)
})

run("parseConfig accepts a known theme and rejects an unknown one", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "vinyl-up" })).theme, "vinyl-up")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "nope" })).theme, "vinyl")
})

run("parseConfig accepts left/center/right textAlign and rejects others", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ textAlign: "left" })).textAlign, "left")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ textAlign: "right" })).textAlign, "right")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ textAlign: "justify" })).textAlign, "center")
})

run("parseConfig accepts the cover theme", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "cover" })).theme, "cover")
})

run("parseConfig accepts the vinyl-disc theme", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "vinyl-disc" })).theme, "vinyl-disc")
})

run("parseConfig accepts the cd and cassette themes", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "cd" })).theme, "cd")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ theme: "cassette" })).theme, "cassette")
})

run("parseConfig drops the removed colorMode and accentColor keys", () => {
  const cfg = Model.parseConfig(JSON.stringify({ colorMode: "classic", accentColor: "#2f5bd8" }))
  assert.strictEqual(cfg.colorMode, undefined)
  assert.strictEqual(cfg.accentColor, undefined)
})

run("parseConfig accepts fontFamily and fontSize within limits", () => {
  const cfg = Model.parseConfig(JSON.stringify({ fontFamily: " Noto Sans ", fontSize: 16 }))
  assert.strictEqual(cfg.fontFamily, "Noto Sans")
  assert.strictEqual(cfg.fontSize, 16)
})

run("parseConfig ignores out-of-range fontSize and over-long fontFamily", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ fontSize: 4 })).fontSize, 0)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ fontSize: 99 })).fontSize, 0)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ fontFamily: "x".repeat(65) })).fontFamily, "")
})

run("parseConfig accepts a boolean showProgress and ignores other types", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ showProgress: false })).showProgress, false)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ showProgress: "no" })).showProgress, true)
})

run("parseConfig accepts the four shadow levels and ignores others", () => {
  for (const level of ["none", "subtle", "regular", "deep"]) assert.strictEqual(Model.parseConfig(JSON.stringify({ shadow: level })).shadow, level)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ shadow: "huge" })).shadow, "regular")
})

run("parseConfig accepts a boolean dimWhenPaused and ignores other types", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ dimWhenPaused: true })).dimWhenPaused, true)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ dimWhenPaused: "yes" })).dimWhenPaused, false)
})

run("sanitizeKeyCombo keeps only MOD + ... + KEY", () => {
  assert.strictEqual(Model.sanitizeKeyCombo("SUPER + SHIFT + M"), "SUPER + SHIFT + M")
  // Hyprland tells "m" from "M" apart, so the key keeps its case; only the
  // modifiers are normalized.
  assert.strictEqual(Model.sanitizeKeyCombo("super+shift+m"), "SUPER + SHIFT + m")
  assert.strictEqual(Model.sanitizeKeyCombo("CTRL + ALT + Delete"), "CTRL + ALT + Delete")
  assert.strictEqual(Model.sanitizeKeyCombo("SHIFT + SUPER + ALT + CTRL + F5"), "SUPER + CTRL + ALT + SHIFT + F5")
  assert.strictEqual(Model.sanitizeKeyCombo("SUPER + KP_0"), "SUPER + KP_0")
  assert.strictEqual(Model.sanitizeKeyCombo("XF86AudioPlay"), "XF86AudioPlay")
  assert.strictEqual(Model.sanitizeKeyCombo("SUPER + SHIFT + XF86AudioNext"), "SUPER + SHIFT + XF86AudioNext")
  // No modifier (except XF86 keys), a repeated modifier, an unknown one,
  // punctuation or anything that could end the Lua string: refused.
  assert.strictEqual(Model.sanitizeKeyCombo("M"), "")
  assert.strictEqual(Model.sanitizeKeyCombo("SUPER + SUPER + M"), "")
  assert.strictEqual(Model.sanitizeKeyCombo("HYPER + M"), "")
  assert.strictEqual(Model.sanitizeKeyCombo('SUPER + A" ) end)'), "")
  assert.strictEqual(Model.sanitizeKeyCombo("SUPER + M; os.execute(\"x\")"), "")
  assert.strictEqual(Model.sanitizeKeyCombo(""), "")
  assert.strictEqual(Model.sanitizeKeyCombo(null), "")
  assert.strictEqual(Model.sanitizeKeyCombo(42), "")
})

run("parseConfig keeps known actions with a safe combo only", () => {
  const cfg = Model.parseConfig(JSON.stringify({
    shortcuts: { toggle: "SUPER + SHIFT + M", next: "XF86AudioNext", bogus: "SUPER + Q", settings: "M", playPause: 7 }
  }))
  assert.deepStrictEqual(cfg.shortcuts, { toggle: "SUPER + SHIFT + M", next: "XF86AudioNext" })
  assert.deepStrictEqual(Model.parseConfig("{").shortcuts, {})
  assert.deepStrictEqual(Model.parseConfig(JSON.stringify({ shortcuts: "nope" })).shortcuts, {})
})

run("comboKeyMask matches the modmask and key of hyprctl binds", () => {
  assert.deepStrictEqual(Model.comboKeyMask("SUPER + SHIFT + M"), { key: "M", mask: 65 })
  assert.deepStrictEqual(Model.comboKeyMask("XF86AudioPlay"), { key: "XF86AUDIOPLAY", mask: 0 })
  assert.strictEqual(Model.comboKeyMask("nonsense"), "")
})

run("findBindingConflict finds the same key and modifiers", () => {
  const binds = [
    { modmask: 64, key: "M", description: "Terminal" },
    { modmask: 80, key: "Comma", description: "Clip manager" },
    { modmask: 0, key: "XF86AudioPlay", description: "Play" },
    { modmask: 64, key: "M", description: "Mouse", mouse: true }
  ]
  assert.strictEqual(Model.findBindingConflict(binds, "M", 65), null)
  assert.strictEqual(Model.findBindingConflict(binds, "M", 64).description, "Terminal")
  assert.strictEqual(Model.findBindingConflict(binds, "COMMA", 80).description, "Clip manager")
  assert.strictEqual(Model.findBindingConflict(binds, "XF86AUDIOPLAY", 0).description, "Play")
  assert.strictEqual(Model.findBindingConflict(binds, "", 0), null)
  // The "locked" bit (128) does not change the combo.
  assert.strictEqual(Model.findBindingConflict([{ modmask: 193, key: "M", description: "Locked" }], "M", 65).description, "Locked")
})

run("normalizeKeyName accepts missing key names and preserves keypad digits", () => {
  assert.strictEqual(Model.normalizeKeyName(undefined), "")
  assert.strictEqual(Model.normalizeKeyName(null), "")
  assert.deepStrictEqual(Model.comboKeyMask("CTRL + KP_7"), { key: "KP_7", mask: 8 })
})

run("shortcutProblem explains conflicts with unnamed or unknown bindings", () => {
  const bind = { key: "Q", modmask: 64 }
  assert.strictEqual(Model.shortcutProblem([bind], "toggle", "SUPER + Q"), "SUPER + Q ya está asignado a «otro atajo de Hyprland».")
  assert.strictEqual(Model.shortcutProblem([{ ...bind, description: "Coverchy: custom" }], "toggle", "SUPER + Q"), "SUPER + Q ya está asignado a «Coverchy: custom».")
})

run("shortcutProblem refuses taken or modifier-less combos", () => {
  const binds = [
    { modmask: 64, key: "Q", description: "Close window", submap: "" },
    { modmask: 65, key: "M", description: "Coverchy: next", submap: "" },
    { modmask: 65, key: "K", description: "Inside a submap", submap: "resize" }
  ]
  assert.strictEqual(Model.shortcutProblem(binds, "toggle", "SUPER + Q"), "SUPER + Q ya está asignado a «Close window».")
  // Another Coverchy action is named with its label.
  assert.strictEqual(Model.shortcutProblem(binds, "toggle", "SUPER + SHIFT + M"), "SUPER + SHIFT + M ya está asignado a «Coverchy: Pista siguiente».")
  // The action's own combo, submap binds and free combos are fine.
  assert.strictEqual(Model.shortcutProblem(binds, "next", "SUPER + SHIFT + M"), "")
  assert.strictEqual(Model.shortcutProblem(binds, "toggle", "SUPER + SHIFT + K"), "")
  assert.strictEqual(Model.shortcutProblem(binds, "toggle", "SUPER + SHIFT + J"), "")
  assert.ok(Model.shortcutProblem(binds, "toggle", "M").indexOf("modificador") !== -1)
  assert.ok(Model.shortcutProblem([], "toggle", 'SUPER + A") os.exit()').indexOf("modificador") !== -1)
})

run("shortcutSyncScript binds only sanitized combos of known actions", () => {
  const script = Model.shortcutSyncScript({ toggle: "super + shift + m", bogus: "SUPER + Q", next: 'SUPER + A") os.exit() --' })
  assert.ok(script.indexOf('local wanted = { toggle = "SUPER + SHIFT + m" }') !== -1)
  assert.strictEqual(script.indexOf("os.exit"), -1)
  assert.strictEqual(script.indexOf("bogus"), -1)
  // Handles, never hl.unbind (it would remove other binds of the combo).
  assert.ok(script.indexOf("h:remove()") !== -1)
  assert.strictEqual(script.indexOf("hl.unbind"), -1)
  assert.ok(script.indexOf('hl.define_submap("coverchy-record"') !== -1)
  assert.ok(Model.shortcutSyncScript(null).indexOf("local wanted = {  }") !== -1)
})

// Runs the sync scripts in a real Lua against a fake `hl` that rejects one
// combo, and returns the combos left bound for each step. Skipped without lua.
const lua = ["lua", "lua5.4"].find(bin => require("child_process").spawnSync(bin, ["-v"]).status === 0)
function runSyncSteps(steps, rejected) {
  const fake = [
    'binds = {}',
    'hl = { dsp = { exec_cmd = function(c) return c end }, define_submap = function() end }',
    'function hl.bind(combo, cmd)',
    // Like Hyprland 0.57.2: a rejected combo returns nil, it does not raise.
    '  if combo == "' + rejected + '" then return nil end',
    '  if type(cmd) ~= "string" then return {} end',
    '  local h = { combo = combo }',
    '  function h:remove() binds[self] = nil end',
    '  binds[h] = true',
    '  return h',
    'end',
    'function dump() local out = {} for h in pairs(binds) do table.insert(out, h.combo) end table.sort(out) print(table.concat(out, ",")) end'
  ]
  const body = steps.map(s => 'pcall(load(' + JSON.stringify(Model.shortcutSyncScript(s)) + ')) dump()')
  const res = require("child_process").spawnSync(lua, ["-"], { input: fake.concat(body).join("\n") })
  assert.strictEqual(String(res.stderr), "")
  return String(res.stdout).trim().split("\n")
}

if (lua) run("shortcutSyncScript keeps the old bind when Hyprland rejects the new one", () => {
  assert.deepStrictEqual(runSyncSteps([
    { toggle: "SUPER + M" },                    // first bind
    { toggle: "SUPER + M" },                    // idempotent
    { toggle: "SUPER + BAD" },                  // rejected: the old one stays
    { toggle: "SUPER + N", next: "SUPER + B" }, // replaced, one bind per action
    { next: "SUPER + B" }                       // removed on purpose
  ], "SUPER + BAD"), ["SUPER + M", "SUPER + M", "SUPER + M", "SUPER + B,SUPER + N", "SUPER + B"])
})
else console.log("skip - shortcutSyncScript Lua run (no lua)")
