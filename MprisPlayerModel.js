// MprisPlayerModel.js
// Pure logic for Coverchy: no Quickshell types, so it is plain Node-testable.

function defaultConfig() {
  return { layer: "overlay", corner: "bottom-right", margin: 24, monitor: "", size: 200, theme: "vinyl", textAlign: "center", fontFamily: "", fontSize: 0, showProgress: true, accentColor: "#d9482b", shadow: "regular", dimWhenPaused: false, avoidBar: true, hideInFullscreen: true, colorMode: "classic" }
}

// Named sizes = side of the square sleeve in pixels (the record peeking out
// of it scales along). A plain number of pixels is clamped to 64-320.
const SIZE_PRESETS = { s: 140, m: 200, l: 280, xl: 320 }
const MIN_SIZE = 64
const MAX_SIZE = 320

const VALID_LAYERS = ["overlay", "background"]
const VALID_THEMES = ["vinyl", "vinyl-up", "vinyl-disc", "cover", "cd", "cassette"]
const VALID_TEXT_ALIGNS = ["left", "center", "right"]
const VALID_CORNERS = ["top-left", "top-right", "bottom-left", "bottom-right"]
const VALID_SHADOWS = ["none", "subtle", "regular", "deep"]
const VALID_COLOR_MODES = ["classic", "omarchy"]

// The theme after `theme` in VALID_THEMES, wrapping around (IPC cycleTheme).
function nextTheme(theme) {
  return VALID_THEMES[(VALID_THEMES.indexOf(theme) + 1) % VALID_THEMES.length]
}

function parseConfig(rawText) {
  const cfg = defaultConfig()
  let parsed
  try {
    parsed = JSON.parse(String(rawText === undefined || rawText === null ? "{}" : rawText))
  } catch (err) {
    return cfg
  }
  if (!parsed || typeof parsed !== "object") return cfg

  if (VALID_LAYERS.indexOf(parsed.layer) !== -1) cfg.layer = parsed.layer
  if (VALID_CORNERS.indexOf(parsed.corner) !== -1) cfg.corner = parsed.corner
  if (VALID_THEMES.indexOf(parsed.theme) !== -1) cfg.theme = parsed.theme
  if (VALID_TEXT_ALIGNS.indexOf(parsed.textAlign) !== -1) cfg.textAlign = parsed.textAlign
  if (typeof parsed.fontFamily === "string") {
    const family = parsed.fontFamily.replace(/[\u0000-\u001f]/g, "").trim()
    if (family.length <= 64) cfg.fontFamily = family
  }
  if (typeof parsed.fontSize === "number" && Math.round(parsed.fontSize) >= 8 && Math.round(parsed.fontSize) <= 32) cfg.fontSize = Math.round(parsed.fontSize)
  if (typeof parsed.accentColor === "string" && /^#[0-9a-fA-F]{6}$/.test(parsed.accentColor.trim())) cfg.accentColor = parsed.accentColor.trim().toLowerCase()
  if (typeof parsed.showProgress === "boolean") cfg.showProgress = parsed.showProgress
  if (typeof parsed.margin === "number" && parsed.margin >= 0 && parsed.margin <= 200) cfg.margin = parsed.margin
  if (typeof parsed.monitor === "string") cfg.monitor = parsed.monitor.slice(0, 64)
  if (typeof parsed.size === "string" && SIZE_PRESETS[parsed.size.trim().toLowerCase()] !== undefined) {
    cfg.size = SIZE_PRESETS[parsed.size.trim().toLowerCase()]
  } else if (typeof parsed.size === "number" && isFinite(parsed.size)) {
    cfg.size = Math.max(MIN_SIZE, Math.min(MAX_SIZE, Math.round(parsed.size)))
  }
  if (VALID_SHADOWS.indexOf(parsed.shadow) !== -1) cfg.shadow = parsed.shadow
  if (typeof parsed.dimWhenPaused === "boolean") cfg.dimWhenPaused = parsed.dimWhenPaused
  if (typeof parsed.avoidBar === "boolean") cfg.avoidBar = parsed.avoidBar
  if (VALID_COLOR_MODES.indexOf(parsed.colorMode) !== -1) cfg.colorMode = parsed.colorMode
  if (typeof parsed.hideInFullscreen === "boolean") cfg.hideInFullscreen = parsed.hideInFullscreen

  return cfg
}

// Quickshell hands us QML sequence wrappers (e.g. Quickshell.screens,
// Mpris.players.values), for which Array.isArray() is false. Accept any
// array-like object instead of only real Arrays.
function toList(value) {
  if (Array.isArray(value)) return value
  if (value && typeof value === "object" && typeof value.length === "number") {
    const out = []
    for (let i = 0; i < value.length; i++) out.push(value[i])
    return out
  }
  return []
}

function hasMetadata(player) {
  return !!(player && (player.trackTitle || player.trackArtist))
}

function selectActivePlayer(players) {
  const list = toList(players)
  let playing = null
  let idle = null
  for (let i = 0; i < list.length; i++) {
    const p = list[i]
    if (!hasMetadata(p)) continue
    if (p.isPlaying && !playing) playing = p
    else if (!idle) idle = p
  }
  return playing || idle || null
}

function sanitizeArtUrl(url) {
  const value = String(url === undefined || url === null ? "" : url)
  if (value.length === 0 || value.length > 2048) return ""
  if (value.indexOf("file://") === 0 || value.indexOf("https://") === 0) return value
  return ""
}

// monitorName "focused" follows Hyprland's focused monitor (focusedName).
function pickScreen(screens, monitorName, focusedName) {
  const list = toList(screens)
  const wanted = monitorName === "focused" ? focusedName : monitorName
  if (wanted) {
    for (let i = 0; i < list.length; i++) {
      if (list[i] && list[i].name === wanted) return list[i]
    }
  }
  return list.length > 0 ? list[0] : null
}

// Port of Omarchy's BarModel.fullscreenOn: whether a true fullscreen window
// (fullscreen bit 2, not maximize) covers the screen on the active workspace,
// or on the special workspace shown above it. screen: { x, y, width, height }.
function isFullscreenOnScreen(toplevels, workspaceId, hasFullscreen, specialWorkspaceName, screen) {
  if (!screen || (!specialWorkspaceName && !hasFullscreen)) return false
  const list = toList(toplevels)
  for (let i = 0; i < list.length; i++) {
    const toplevel = list[i]
    if (!toplevel || !toplevel.workspace) continue
    if (specialWorkspaceName) {
      if (toplevel.workspace.name !== specialWorkspaceName) continue
    } else if (toplevel.workspace.id !== workspaceId) continue
    const ipc = toplevel.lastIpcObject
    if (!ipc || (Number(ipc.fullscreen) & 2) === 0 || !ipc.at || !ipc.size) continue
    // IPC geometry rounds logical pixels at fractional scales.
    if (ipc.at[0] <= screen.x + 1 && ipc.at[1] <= screen.y + 1
        && ipc.at[0] + ipc.size[0] >= screen.x + screen.width - 1
        && ipc.at[1] + ipc.size[1] >= screen.y + screen.height - 1) return true
  }
  return false
}

function normalizeAppName(name) {
  return String(name === undefined || name === null ? "" : name).trim().toLowerCase().replace(/\.desktop$/, "")
}

// The Hyprland window of an MPRIS player, matched by the player's desktop
// entry or identity: exact app id first, then app id containing the name
// (org.mozilla.firefox), then window title. windows: [{ address, appId, title }].
// Returns "0x..." or "" (the address goes into a Hyprland dispatch, so
// anything that is not hex is refused).
function findPlayerWindowAddress(windows, desktopEntry, identity) {
  const names = [normalizeAppName(desktopEntry), normalizeAppName(identity)].filter(n => n.length > 0)
  if (names.length === 0) return ""
  const list = toList(windows)
  const matchers = [
    (w, n) => normalizeAppName(w.appId) === n,
    (w, n) => n.length >= 3 && normalizeAppName(w.appId).indexOf(n) !== -1,
    (w, n) => n.length >= 3 && normalizeAppName(w.title).indexOf(n) !== -1
  ]
  for (let m = 0; m < matchers.length; m++) {
    for (let n = 0; n < names.length; n++) {
      for (let i = 0; i < list.length; i++) {
        const w = list[i]
        if (!w || !matchers[m](w, names[n])) continue
        let address = String(w.address || "").trim()
        if (address && address.indexOf("0x") !== 0) address = "0x" + address
        if (/^0x[0-9a-f]+$/i.test(address)) return address
      }
    }
  }
  return ""
}

if (typeof module !== "undefined") {
  module.exports = {
    defaultConfig: defaultConfig,
    parseConfig: parseConfig,
    nextTheme: nextTheme,
    hasMetadata: hasMetadata,
    selectActivePlayer: selectActivePlayer,
    sanitizeArtUrl: sanitizeArtUrl,
    pickScreen: pickScreen,
    isFullscreenOnScreen: isFullscreenOnScreen,
    findPlayerWindowAddress: findPlayerWindowAddress
  }
}
