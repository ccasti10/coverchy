// MprisPlayerModel.js
// Pure logic for Coverchy: no Quickshell types, so it is plain Node-testable.

function defaultConfig() {
  return { layer: "overlay", corner: "bottom-right", margin: 24, monitor: "", size: 143, theme: "vinyl", textAlign: "center", fontFamily: "", fontSize: 0, showProgress: true, shadow: "regular", dimWhenPaused: false, avoidBar: true, hideInFullscreen: true, shortcuts: {} }
}

// Named sizes = side of the square sleeve in pixels (the record peeking out
// of it scales along). A plain number of pixels is clamped to 64-320.
// S is 100 px; M, L and XL keep the 140/200/280/320 proportions of 1.x.
const SIZE_PRESETS = { s: 100, m: 143, l: 200, xl: 229 }
const MIN_SIZE = 64
const MAX_SIZE = 320

const VALID_LAYERS = ["overlay", "background"]
const VALID_THEMES = ["vinyl", "vinyl-up", "vinyl-disc", "cover", "cd", "cassette", "turntable", "polaroid", "glass"]
const VALID_TEXT_ALIGNS = ["left", "center", "right"]
const VALID_CORNERS = ["top-left", "top-right", "bottom-left", "bottom-right"]
const VALID_SHADOWS = ["none", "subtle", "regular", "deep"]

// The actions a keyboard shortcut can drive: the ShellIpc methods of Coverchy.qml.
const SHORTCUT_ACTIONS = ["toggle", "settings", "playPause", "next", "previous", "openPlayer", "cycleTheme", "toggleLayer"]

// The theme after `theme` in VALID_THEMES, wrapping around (IPC cycleTheme).
function nextTheme(theme) {
  return VALID_THEMES[(VALID_THEMES.indexOf(theme) + 1) % VALID_THEMES.length]
}

// Whether the config file holds one JSON object. Anything else (a broken or
// half-written file) must not replace the settings in use or be overwritten.
function isConfigText(rawText) {
  try {
    const parsed = JSON.parse(String(rawText))
    return !!parsed && typeof parsed === "object" && !Array.isArray(parsed)
  } catch (err) {
    return false
  }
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
  if (typeof parsed.showProgress === "boolean") cfg.showProgress = parsed.showProgress
  if (typeof parsed.margin === "number" && parsed.margin >= 0 && parsed.margin <= 200) cfg.margin = parsed.margin
  if (typeof parsed.monitor === "string") cfg.monitor = parsed.monitor.slice(0, 64)
  const sizeName = typeof parsed.size === "string" ? parsed.size.trim().toLowerCase() : ""
  if (Object.prototype.hasOwnProperty.call(SIZE_PRESETS, sizeName)) {
    cfg.size = SIZE_PRESETS[sizeName]
  } else if (typeof parsed.size === "number" && isFinite(parsed.size)) {
    cfg.size = Math.max(MIN_SIZE, Math.min(MAX_SIZE, Math.round(parsed.size)))
  }
  if (VALID_SHADOWS.indexOf(parsed.shadow) !== -1) cfg.shadow = parsed.shadow
  if (typeof parsed.dimWhenPaused === "boolean") cfg.dimWhenPaused = parsed.dimWhenPaused
  if (typeof parsed.avoidBar === "boolean") cfg.avoidBar = parsed.avoidBar
  if (typeof parsed.hideInFullscreen === "boolean") cfg.hideInFullscreen = parsed.hideInFullscreen

  // shortcuts: { action: "SUPER + SHIFT + M" }; unknown actions and combos
  // that are not safe Lua go away, so the rest of the config still loads.
  if (parsed.shortcuts && typeof parsed.shortcuts === "object") {
    for (const action of SHORTCUT_ACTIONS) {
      // Only strings: String() of an object can throw ({"toString": null}).
      const combo = typeof parsed.shortcuts[action] === "string" ? sanitizeKeyCombo(parsed.shortcuts[action]) : ""
      if (combo !== "") cfg.shortcuts[action] = combo
    }
  }

  return cfg
}

// The modifier bits of `hyprctl binds -j` (modmask): SUPER 64, CTRL 8, ALT 4,
// SHIFT 1, plus 128 for "locked".
const HYPR_MODS = { SUPER: 64, CTRL: 8, ALT: 4, SHIFT: 1 }

// A key combo as it is written ("SUPER + SHIFT + M") goes into Lua code, so
// it is a trust boundary: only MOD + ... + KEY, modifiers from SUPER SHIFT
// CTRL ALT (each once, written in this order) and one key of 1-24 letters,
// digits or underscores (letters, F1-F24, XF86 names). At least one modifier,
// unless the key is an XF86 key. Anything else gives "".
function sanitizeKeyCombo(text) {
  const parts = String(text === undefined || text === null ? "" : text).split("+").map(p => p.trim()).filter(p => p !== "")
  if (parts.length === 0 || parts.length > 5) return ""
  const key = parts.pop()
  if (!/^[A-Za-z0-9_]{1,24}$/.test(key)) return ""
  if (!key.startsWith("XF86") && parts.length === 0) return ""
  const order = []
  for (const mod of parts) {
    const name = mod.toUpperCase()
    if (HYPR_MODS[name] === undefined || order.indexOf(name) !== -1) return ""
    order.push(name)
  }
  order.sort((a, b) => HYPR_MODS[b] - HYPR_MODS[a])
  return (order.length > 0 ? order.join(" + ") + " + " : "") + key
}

// A punctuation key as `hyprctl binds -j` reports it, so a recorded combo can
// be compared with the existing bindings. Verified on Hyprland 0.57.2 (the
// names hl.bind accepts): the punctuation and editing keys keep their
// Hyprland spelling, upper-cased (Comma, Period, Plus, Minus, Slash,
// Backslash, Space, BackSpace -> BACKSPACE, grave, Left, parenleft); only
// KP_0.. is rewritten (binds report KP_NONE).
function normalizeKeyName(key) {
  const k = String(key === undefined || key === null ? "" : key)
  return /^KP_[0-9]$/.test(k) ? "KP_" + k.slice(3) : k.toUpperCase()
}

// The key and modifier mask of a combo, as `hyprctl binds -j` reports them:
// { key: "M", mask: 65 }. "" when the combo is not one of ours.
function comboKeyMask(combo) {
  const clean = sanitizeKeyCombo(combo)
  if (clean === "") return ""
  const parts = clean.split(" + ")
  const key = parts.pop()
  let mask = 0
  for (const mod of parts) mask |= HYPR_MODS[mod]
  return { key: normalizeKeyName(key), mask }
}

// The same combo (same key, same modifiers) in a key event or in Hyprland's
// current binds. bindings: [{ modmask, key }] from `hyprctl binds -j`.
// The first match, or null.
function findBindingConflict(bindings, key, mask) {
  if (!key) return null
  const list = toList(bindings)
  for (const b of list) {
    if (!b || b.mouse) continue
    if (normalizeKeyName(b.key) === key && ((Number(b.modmask) || 0) & ~128) === mask) return b
  }
  return null
}

// The Hyprland submap active while a shortcut is recorded: it has no binds
// but Escape, so every other combo, taken ones included, reaches the window.
const RECORD_SUBMAP = "coverchy-record"

// How the settings window and its messages name each action.
const SHORTCUT_LABELS = {
  toggle: "Mostrar u ocultar", settings: "Ajustes", playPause: "Reproducir / pausa",
  next: "Pista siguiente", previous: "Pista anterior", openPlayer: "Traer reproductor",
  cycleTheme: "Siguiente estilo", toggleLayer: "Cambiar de capa"
}

// Why a recorded combo cannot be saved for `action`, or "" when it can.
// binds: `hyprctl binds -j`. Only the global binds count (not those of a
// submap, such as the recording one), and the action's own bind does not.
function shortcutProblem(binds, action, combo) {
  const parsed = comboKeyMask(combo)
  if (parsed === "") return "Usa al menos un modificador (SUPER, CTRL, ALT o SHIFT) y una letra, un número o F1-F24."
  const others = toList(binds).filter(b => b && !b.submap && b.description !== "Coverchy: " + action)
  const found = findBindingConflict(others, parsed.key, parsed.mask)
  if (!found) return ""
  const description = String(found.description || "")
  const owner = description.indexOf("Coverchy: ") === 0
    ? "Coverchy: " + (SHORTCUT_LABELS[description.slice(10)] || description.slice(10))
    : (description || "otro atajo de Hyprland")
  return sanitizeKeyCombo(combo) + " ya está asignado a «" + owner + "»."
}

// The Lua that makes Hyprland's binds match `shortcuts`, run with
// `hyprctl eval`. The handles live in Hyprland's Lua state, so a bind is
// removed with handle:remove(), which (unlike hl.unbind) leaves any other
// bind of the same combo alone. Hyprland drops that state together with the
// binds when it reloads its config, and keeps both across a shell restart,
// so the handles always match the binds. It also defines the recording
// submap once (defining it twice duplicates its binds). Combos are
// sanitized and actions come from a fixed list, so nothing here can end a
// Lua string. `hyprctl eval` prints only "ok" for a return value, so
// failures come back through error(). A rejected combo (unknown key) makes
// hl.bind log an error and return nil, not raise (Hyprland 0.57.2), so the
// old bind is removed only once the new one has a handle.
function shortcutSyncScript(shortcuts) {
  const wanted = shortcuts && typeof shortcuts === "object" ? shortcuts : {}
  const entries = SHORTCUT_ACTIONS.map(a => {
    const combo = sanitizeKeyCombo(wanted[a])
    return combo === "" ? null : a + ' = "' + combo + '"'
  }).filter(e => e !== null)
  return [
    'coverchy_binds = coverchy_binds or {}',
    'coverchy_combos = coverchy_combos or {}',
    'if not coverchy_record_submap then',
    '  hl.define_submap("' + RECORD_SUBMAP + '", function()',
    '    hl.bind("Escape", function() hl.dispatch(hl.dsp.submap("reset")); hl.dispatch(hl.dsp.exec_cmd("omarchy-shell coverchy cancelRecording")) end, { description = "Coverchy: cancelar grabación" })',
    '  end)',
    '  coverchy_record_submap = true',
    'end',
    'local wanted = { ' + entries.join(", ") + ' }',
    'local failed = {}',
    'for _, action in ipairs({ "' + SHORTCUT_ACTIONS.join('", "') + '" }) do',
    '  local h = coverchy_binds[action]',
    '  local alive = h ~= nil and tostring(h) ~= "HL.Keybind(expired)"',
    '  local combo = wanted[action]',
    '  if not (alive and coverchy_combos[action] == combo) then',
    '    local ok, handle = true, nil',
    '    if combo then',
    '      ok, handle = pcall(hl.bind, combo, hl.dsp.exec_cmd("omarchy-shell coverchy " .. action), { description = "Coverchy: " .. action })',
    '      ok = ok and handle ~= nil',
    '    end',
    '    if ok then',
    '      if alive then h:remove() end',
    '      coverchy_binds[action] = handle',
    '      coverchy_combos[action] = combo',
    '    else',
    '      table.insert(failed, combo)',
    '    end',
    '  end',
    'end',
    'if #failed > 0 then error("COVERCHY_FAILED:" .. table.concat(failed, ", ")) end',
    ''
  ].join("\n")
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
    isConfigText: isConfigText,
    nextTheme: nextTheme,
    hasMetadata: hasMetadata,
    selectActivePlayer: selectActivePlayer,
    sanitizeArtUrl: sanitizeArtUrl,
    pickScreen: pickScreen,
    isFullscreenOnScreen: isFullscreenOnScreen,
    findPlayerWindowAddress: findPlayerWindowAddress,
    SHORTCUT_ACTIONS: SHORTCUT_ACTIONS,
    sanitizeKeyCombo: sanitizeKeyCombo,
    normalizeKeyName: normalizeKeyName,
    comboKeyMask: comboKeyMask,
    findBindingConflict: findBindingConflict,
    SHORTCUT_LABELS: SHORTCUT_LABELS,
    RECORD_SUBMAP: RECORD_SUBMAP,
    shortcutProblem: shortcutProblem,
    shortcutSyncScript: shortcutSyncScript
  }
}
