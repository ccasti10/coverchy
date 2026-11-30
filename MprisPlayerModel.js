// MprisPlayerModel.js
// Pure logic for Coverchy: no Quickshell types, so it is plain Node-testable.

function defaultConfig() {
  return { layer: "overlay", corner: "bottom-right", margin: 24, monitor: "", size: 200 }
}

const VALID_LAYERS = ["overlay", "background"]
const VALID_CORNERS = ["top-left", "top-right", "bottom-left", "bottom-right"]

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
  if (typeof parsed.margin === "number" && parsed.margin >= 0 && parsed.margin <= 200) cfg.margin = parsed.margin
  if (typeof parsed.monitor === "string") cfg.monitor = parsed.monitor.slice(0, 64)
  if (typeof parsed.size === "number" && parsed.size >= 100 && parsed.size <= 400) cfg.size = parsed.size

  return cfg
}

function hasMetadata(player) {
  return !!(player && (player.trackTitle || player.trackArtist))
}

function selectActivePlayer(players) {
  const list = Array.isArray(players) ? players : []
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

function pickScreen(screens, monitorName) {
  const list = Array.isArray(screens) ? screens : []
  if (monitorName) {
    for (let i = 0; i < list.length; i++) {
      if (list[i] && list[i].name === monitorName) return list[i]
    }
  }
  return list.length > 0 ? list[0] : null
}

if (typeof module !== "undefined") {
  module.exports = {
    defaultConfig: defaultConfig,
    parseConfig: parseConfig,
    hasMetadata: hasMetadata,
    selectActivePlayer: selectActivePlayer,
    sanitizeArtUrl: sanitizeArtUrl,
    pickScreen: pickScreen
  }
}
