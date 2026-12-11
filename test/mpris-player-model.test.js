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
    size: 200,
    theme: "vinyl",
    textAlign: "center",
    fontFamily: "",
    fontSize: 0,
    showProgress: true,
    accentColor: "#d9482b",
    shadow: "regular",
    dimWhenPaused: false,
    avoidBar: true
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
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: NaN })).size, 200)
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
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "s" })).size, 140)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "M" })).size, 200)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "l" })).size, 280)
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: " XL " })).size, 320)
})

run("parseConfig ignores an unknown named size", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ size: "huge" })).size, 200)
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

run("parseConfig accepts a #rrggbb accentColor and rejects anything else", () => {
  assert.strictEqual(Model.parseConfig(JSON.stringify({ accentColor: "#2F5BD8" })).accentColor, "#2f5bd8")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ accentColor: "red" })).accentColor, "#d9482b")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ accentColor: "#12345" })).accentColor, "#d9482b")
  assert.strictEqual(Model.parseConfig(JSON.stringify({ accentColor: 7 })).accentColor, "#d9482b")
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
