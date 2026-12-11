import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.Commons
import "MprisPlayerModel.js" as MprisPlayerModel

Item {
  id: root
  property var shell: null

  readonly property string home: Quickshell.env("HOME")
  // The plugin's own folder, wherever it was installed.
  readonly property string pluginDir: decodeURIComponent(Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "")).replace(/\/$/, "")
  // Outside the plugin folder on purpose: the shell reloads a plugin whenever a
  // file inside its folder is written, which closed the settings window on
  // every change.
  readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/omarchy/coverchy.json"
  // Where versions up to 1.2 kept it: read once to migrate when the new file
  // does not exist yet.
  readonly property string legacyConfigPath: root.pluginDir + "/settings.json"

  property var config: MprisPlayerModel.defaultConfig()

  // The layer-shell layer only takes effect reliably when the surface is
  // created with it: a layer change landing right after the surface maps is
  // dropped (observed: WlrLayershell.layer reads Background while Hyprland
  // keeps the surface on the top layer). So the panel stays hidden until the
  // settings file has been read, and a later layer change hides the panel
  // for one beat so the surface is re-created on the new layer.
  property bool configReady: false
  property string appliedLayer: ""

  function applyConfig(cfg) {
    var layerChanged = root.configReady && cfg.layer !== root.appliedLayer
    var shortcutsChanged = JSON.stringify(cfg.shortcuts) !== JSON.stringify(root.config.shortcuts)
    root.config = cfg
    if (shortcutsChanged || !root.configReady) root.syncShortcuts()
    root.appliedLayer = cfg.layer
    if (layerChanged) {
      root.configReady = false
      layerRebuild.restart()
    } else {
      root.configReady = true
    }
  }

  // Settings card (right click on the widget). Values are written back to
  // settings.json; the file watcher above applies them live.
  readonly property string themeFile: root.config.theme === "vinyl-up" ? "VinylUpTheme.qml"
    : root.config.theme === "vinyl-disc" ? "VinylDiscTheme.qml"
    : root.config.theme === "cover" ? "CoverTheme.qml"
    : root.config.theme === "cd" ? "CdTheme.qml"
    : root.config.theme === "cassette" ? "CassetteTheme.qml" : "VinylTheme.qml"

  property bool settingsOpen: false
  // IPC hide/show; for this session only, never saved.
  property bool hiddenByUser: false

  // Locking the session closes the settings window, and it cannot be opened
  // while locked, so it is not waiting there after unlocking.
  readonly property bool sessionLocked: !!(root.shell && root.shell.sessionLocked)
  onSessionLockedChanged: if (root.sessionLocked) root.settingsOpen = false

  // "Informar issue": runs tools/diagnose.sh and puts the report on the
  // clipboard, ready to paste into a GitHub issue.
  readonly property string diagnoseScript: root.pluginDir + "/tools/diagnose.sh"
  property bool diagnosticsCopied: false

  Process {
    id: diagnoseProcess
    command: ["bash", "-c", "bash \"$1\" | wl-copy", "_", root.diagnoseScript]
    onExited: (code) => {
      root.diagnosticsCopied = code === 0
      diagnosticsReset.restart()
    }
  }

  Timer {
    id: diagnosticsReset
    interval: 2500
    onTriggered: root.diagnosticsCopied = false
  }

  // colorMode "omarchy": text and accent follow the current Omarchy theme live.
  readonly property bool omarchyColors: root.config.colorMode === "omarchy"
  readonly property color inkColor: root.omarchyColors ? Color.foreground : "#f5ead6"
  readonly property string accentColor: root.omarchyColors ? String(Color.accent) : root.config.accentColor

  readonly property string sizeName: {
    var s = root.config.size
    return s === 140 ? "s" : s === 200 ? "m" : s === 280 ? "l" : s === 320 ? "xl" : ""
  }

  function saveSetting(key, value) {
    // Copy every key, so a key the settings window does not show is kept.
    var next = Object.assign({}, root.config)
    if (root.sizeName !== "") next.size = root.sizeName
    next[key] = value
    var text = JSON.stringify(next, null, 2) + "\n"
    // Apply now instead of waiting for the file watcher: on quick clicks it
    // can miss the last write and leave the widget on an older value.
    root.applyConfig(MprisPlayerModel.parseConfig(text))
    settingsFile.setText(text)
  }

  Timer {
    id: layerRebuild
    interval: 100
    onTriggered: root.configReady = true
  }

  FileView {
    id: settingsFile
    path: root.configPath
    watchChanges: true
    printErrors: false
    // Synchronous writes, so a reload never reads the value before the last click.
    blockWrites: true
    onLoaded: root.applyConfig(MprisPlayerModel.parseConfig(text()))
    onLoadFailed: legacySettingsFile.path = root.legacyConfigPath
    onFileChanged: reload()
  }

  FileView {
    id: legacySettingsFile
    printErrors: false
    onLoaded: {
      root.applyConfig(MprisPlayerModel.parseConfig(text()))
      settingsFile.setText(text())
    }
    onLoadFailed: root.applyConfig(MprisPlayerModel.defaultConfig())
  }

  readonly property var players: Mpris.players ? Mpris.players.values : []
  // Sticky selection: once a player is shown, keep it (even while paused) as
  // long as it still has metadata, so pausing from the widget and pressing
  // play again resumes the same player instead of jumping to another paused
  // one. A different player only takes over when it is actually playing and
  // the remembered one is not, or when the remembered one disappears.
  property string stickyKey: ""

  function playerKey(p) {
    return p ? String(p.dbusName || "") : ""
  }

  readonly property var stickyPlayer: {
    if (!root.stickyKey) return null
    var list = root.players
    for (var i = 0; i < list.length; i++) {
      if (root.playerKey(list[i]) === root.stickyKey && MprisPlayerModel.hasMetadata(list[i])) return list[i]
    }
    return null
  }

  readonly property var activePlayer: {
    var sticky = root.stickyPlayer
    var generic = MprisPlayerModel.selectActivePlayer(root.players)
    if (sticky && (sticky.isPlaying || !(generic && generic.isPlaying))) return sticky
    return generic
  }

  // Deferred: writing stickyKey synchronously from this handler re-enters the
  // activePlayer binding and Qt reports a binding loop.
  function rememberActivePlayer() {
    var key = root.playerKey(root.activePlayer)
    if (key && key !== root.stickyKey) root.stickyKey = key
  }
  onActivePlayerChanged: Qt.callLater(root.rememberActivePlayer)
  readonly property bool hasMedia: MprisPlayerModel.hasMetadata(root.activePlayer)
  readonly property string title: root.activePlayer ? (root.activePlayer.trackTitle || "") : ""
  readonly property string artist: root.activePlayer ? (root.activePlayer.trackArtist || "") : ""
  readonly property string album: root.activePlayer ? (root.activePlayer.trackAlbum || "") : ""
  readonly property string artUrl: MprisPlayerModel.sanitizeArtUrl(root.activePlayer ? root.activePlayer.trackArtUrl : "")
  readonly property bool playing: root.activePlayer ? !!root.activePlayer.isPlaying : false
  // MPRIS position is not pushed by D-Bus; poll it while playing.
  readonly property real position: root.activePlayer && root.activePlayer.positionSupported ? root.activePlayer.position : 0
  readonly property real length: root.activePlayer && root.activePlayer.lengthSupported ? root.activePlayer.length : 0
  readonly property bool canSeek: root.activePlayer !== null && !!root.activePlayer.canSeek && root.activePlayer.positionSupported

  Timer {
    interval: 1000
    repeat: true
    running: root.playing && panel.visible
    onTriggered: { if (root.activePlayer) root.activePlayer.positionChanged() }
  }

  // Bring the player's own window forward (MPRIS Raise), whichever app it is.
  // Focus the player's window through Hyprland when it can be found: it also
  // switches workspace, and many apps ignore MPRIS Raise under Wayland.
  function openPlayer() {
    var p = root.activePlayer
    if (!p) return
    var windows = []
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var t = toplevels[i]
      windows.push({ address: t.address, appId: t.wayland ? t.wayland.appId : "", title: t.title })
    }
    var address = MprisPlayerModel.findPlayerWindowAddress(windows, p.desktopEntry, p.identity)
    if (address !== "") {
      var target = "window = \"address:" + address + "\""
      Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
      Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
    } else if (p.canRaise) {
      p.raise()
    }
  }

  readonly property bool volumeSupported: root.activePlayer !== null && !!root.activePlayer.volumeSupported
  readonly property real volume: root.volumeSupported ? root.activePlayer.volume : 1

  function setVolume(value) {
    var p = root.activePlayer
    if (p && p.volumeSupported) p.volume = Math.max(0, Math.min(1, value))
  }

  function seekTo(seconds) {
    var p = root.activePlayer
    if (p && p.canSeek && p.positionSupported) p.position = seconds
  }

  readonly property bool canNext: root.activePlayer !== null && !!root.activePlayer.canGoNext
  readonly property bool canPrev: root.activePlayer !== null && !!root.activePlayer.canGoPrevious

  // monitor "focused": follow Hyprland's focused monitor, but not while the
  // settings window is open, so it does not jump screens under the pointer.
  readonly property string hyprFocusedMonitor: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
  property string followedMonitor: ""
  onHyprFocusedMonitorChanged: if (!root.settingsOpen) root.followedMonitor = root.hyprFocusedMonitor
  onSettingsOpenChanged: {
    if (root.settingsOpen) return
    root.followedMonitor = root.hyprFocusedMonitor
    // The window is unloaded on close, so it cannot report the end itself.
    root.recordingShortcut = false
  }
  Component.onCompleted: root.followedMonitor = root.hyprFocusedMonitor

  readonly property var targetScreen: MprisPlayerModel.pickScreen(Quickshell.screens, root.config.monitor, root.followedMonitor)
  // hideInFullscreen: Hyprland 0.56 drops top layers under a fullscreen window
  // but lifts them back on some events, so the overlay widget hides itself.
  readonly property bool targetFullscreen: {
    var screen = root.targetScreen
    var monitor = screen ? Hyprland.monitorFor(screen) : null
    var workspace = monitor ? monitor.activeWorkspace : null
    var ipc = monitor ? monitor.lastIpcObject : null
    var special = ipc ? ipc.specialWorkspace : null
    return !!workspace && !!ipc && MprisPlayerModel.isFullscreenOnScreen(Hyprland.toplevels.values,
      workspace.id, workspace.hasFullscreen, special && special.name ? special.name : null,
      { x: ipc.x, y: ipc.y, width: screen.width, height: screen.height })
  }
  readonly property bool fullscreenBlocked: root.config.hideInFullscreen && root.config.layer === "overlay" && root.targetFullscreen

  // Hyprland's toplevel and workspace snapshots do not follow fullscreen on
  // their own (same refresh as Omarchy's bar).
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "fullscreen" || name === "activewindowv2" || name === "moveworkspacev2") {
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
      } else if (name === "activespecial") {
        Hyprland.refreshMonitors()
        Hyprland.refreshToplevels()
      }
    }
  }

  readonly property bool anchorTop: root.config.corner.indexOf("top") !== -1
  readonly property bool anchorBottom: root.config.corner.indexOf("bottom") !== -1
  readonly property bool anchorLeft: root.config.corner.indexOf("left") !== -1
  readonly property bool anchorRight: root.config.corner.indexOf("right") !== -1

  function togglePlaying() {
    var p = root.activePlayer
    if (!p) return
    if (p.canTogglePlaying) p.togglePlaying()
    else if (p.isPlaying && p.canPause) p.pause()
    else if (!p.isPlaying && p.canPlay) p.play()
  }

  function nextTrack() {
    if (root.activePlayer && root.activePlayer.canGoNext) root.activePlayer.next()
  }

  function previousTrack() {
    if (root.activePlayer && root.activePlayer.canGoPrevious) root.activePlayer.previous()
  }

  // User keyboard shortcuts (config `shortcuts`): recorded in the settings
  // window and bound at runtime with `hyprctl eval`, so no Hyprland config
  // file is touched. Each sync reads Hyprland's binds and changes only what
  // differs (planShortcutBinds), so it is safe on startup, after a shell
  // restart (the binds outlive the shell) and after Hyprland reloads its
  // config (which drops them).
  property bool syncPending: false
  function syncShortcuts() {
    root.syncPending = true
    if (!bindsProcess.running && !evalProcess.running) bindsProcess.running = true
  }

  // Hyprland's current bindings: the sync's starting point, and the conflict
  // check before a recorded combo is saved.
  property var currentBinds: []
  Process {
    id: bindsProcess
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.currentBinds = JSON.parse(String(text)) } catch (err) { return }
        if (root.syncPending) root.applyShortcutPlan()
      }
    }
  }

  function applyShortcutPlan() {
    root.syncPending = false
    var plan = MprisPlayerModel.planShortcutBinds(root.currentBinds, root.config.shortcuts)
    if (plan.unbind.length === 0 && plan.bind.length === 0) return
    // Combos passed sanitizeKeyCombo and actions come from a fixed list, so
    // nothing here can end the Lua strings. hl.unbind takes every bind of the
    // combo; the conflict check keeps others off Coverchy's combos.
    var script = 'local failed = {}\n'
    for (const combo of plan.unbind) script += 'pcall(hl.unbind, "' + combo + '")\n'
    for (const b of plan.bind) {
      script += 'if not pcall(hl.bind, "' + b.combo + '", hl.dsp.exec_cmd("omarchy-shell coverchy ' + b.action
        + '"), { description = "Coverchy: ' + b.action + '" }) then table.insert(failed, "' + b.combo + '") end\n'
    }
    script += 'return table.concat(failed, ", ")\n'
    evalProcess.command = ["hyprctl", "eval", script]
    evalProcess.running = true
  }

  Process {
    id: evalProcess
    stdout: StdioCollector {
      onStreamFinished: {
        var failed = String(text).trim()
        if (failed !== "" && failed !== "ok") root.settingsNotice = "Hyprland no aceptó: " + failed
      }
    }
    // Refresh the list (and run a sync asked for meanwhile).
    onExited: bindsProcess.running = true
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event && String(event.name) === "configreloaded") root.syncShortcuts()
    }
  }

  // Shown in the Atajos card: a combo refused before saving, or one Hyprland
  // did not accept. Cleared when a new recording starts.
  property string settingsNotice: ""
  // Set by the settings window while a shortcut is being recorded.
  property bool recordingShortcut: false
  onRecordingShortcutChanged: if (root.recordingShortcut) root.settingsNotice = ""

  // The description of a binding that already uses `combo`, or "". The
  // action's own bind does not count.
  function findConflict(action, combo) {
    var parsed = MprisPlayerModel.comboKeyMask(combo)
    if (parsed === "") return ""
    var others = root.currentBinds.filter(function (b) { return b && b.description !== "Coverchy: " + action })
    var found = MprisPlayerModel.findBindingConflict(others, parsed.key, parsed.mask)
    return found ? String(found.description || found.key) : ""
  }

  // For Hyprland bindings: omarchy-shell coverchy <method>
  ShellIpc {
    target: "coverchy"

    function toggle(): string { root.hiddenByUser = !root.hiddenByUser; return root.hiddenByUser ? "hidden" : "shown" }
    function show(): string { root.hiddenByUser = false; return "ok" }
    function hide(): string { root.hiddenByUser = true; return "ok" }
    function settings(): string {
      if (root.sessionLocked) return "locked"
      root.settingsOpen = !root.settingsOpen
      return root.settingsOpen ? "open" : "closed"
    }
    function toggleLayer(): string {
      root.saveSetting("layer", root.config.layer === "overlay" ? "background" : "overlay")
      return root.config.layer
    }
    function cycleTheme(): string {
      root.saveSetting("theme", MprisPlayerModel.nextTheme(root.config.theme))
      return root.config.theme
    }
    function playPause(): string { root.togglePlaying(); return "ok" }
    function next(): string { root.nextTrack(); return "ok" }
    function previous(): string { root.previousTrack(); return "ok" }
    function openPlayer(): string { root.openPlayer(); return "ok" }
  }

  PanelWindow {
    id: panel
    screen: root.targetScreen
    visible: root.configReady && root.hasMedia && root.targetScreen !== null && !root.fullscreenBlocked && !root.hiddenByUser
    color: "transparent"
    implicitWidth: themeLoader.item ? themeLoader.item.implicitWidth : root.config.size + 48
    implicitHeight: themeLoader.item ? themeLoader.item.implicitHeight : root.config.size + 132

    anchors.top: root.anchorTop
    anchors.bottom: root.anchorBottom
    anchors.left: root.anchorLeft
    anchors.right: root.anchorRight

    margins.top: root.anchorTop ? root.config.margin : 0
    margins.bottom: root.anchorBottom ? root.config.margin : 0
    margins.left: root.anchorLeft ? root.config.margin : 0
    margins.right: root.anchorRight ? root.config.margin : 0

    WlrLayershell.namespace: "coverchy"
    WlrLayershell.layer: root.config.layer === "background" ? WlrLayer.Background : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // Normal keeps the widget off exclusive zones (Omarchy's bar, other panels);
    // the bar drops its zone itself while hidden.
    exclusionMode: root.config.avoidBar ? ExclusionMode.Normal : ExclusionMode.Ignore

    // Input only lands on the theme's visible content; the transparent
    // padding around it passes clicks and scroll to whatever is underneath.
    // (themeLoader.item itself is stretched to the whole window by the
    // Loader's anchors.fill, so it would not narrow anything.)
    mask: Region {
      item: themeLoader.status === Loader.Ready && themeLoader.item.inputItem ? themeLoader.item.inputItem : null
    }

    Loader {
      id: themeLoader
      anchors.fill: parent
      source: Qt.resolvedUrl(root.themeFile)
      // "Atenuar al pausar": fade while paused, back to full on hover so the
      // controls stay readable.
      opacity: root.config.dimWhenPaused && !root.playing && !widgetHover.hovered ? 0.4 : 1
      Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
      HoverHandler { id: widgetHover }
    }

    Binding { target: themeLoader.item; property: "title"; value: root.title; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "artist"; value: root.artist; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "album"; value: root.album; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "artUrl"; value: root.artUrl; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "playing"; value: root.playing; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "position"; value: root.position; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "length"; value: root.length; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "canSeek"; value: root.canSeek; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "textAlign"; value: root.config.textAlign; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "fontFamily"; value: root.config.fontFamily; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "volume"; value: root.volume; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "volumeSupported"; value: root.volumeSupported; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "showProgress"; value: root.config.showProgress; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "fontSize"; value: root.config.fontSize; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "canNext"; value: root.canNext; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "canPrev"; value: root.canPrev; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "discSize"; value: root.config.size; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "accentColor"; value: root.accentColor; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "inkColor"; value: root.inkColor; when: themeLoader.status === Loader.Ready }
    Binding { target: themeLoader.item; property: "shadowStrength"; value: ({ none: 0, subtle: 0.5, regular: 1, deep: 1.6 })[root.config.shadow]; when: themeLoader.status === Loader.Ready }

    Connections {
      target: themeLoader.item
      function onPlayPauseRequested() { root.togglePlaying() }
      function onNextRequested() { root.nextTrack() }
      function onPreviousRequested() { root.previousTrack() }
      function onSeekRequested(seconds) { root.seekTo(seconds) }
      function onVolumeRequested(value) { root.setVolume(value) }
      function onOpenPlayerRequested() { root.openPlayer() }
      function onSettingsRequested() { root.settingsOpen = !root.settingsOpen && !root.sessionLocked }
    }
  }

  // Invisible full-screen catcher behind the settings card: any click
  // outside the card closes it. It sits on the Top layer, below the card
  // (overlay) and, in overlay mode, below the widget itself, so a right
  // click on the widget still toggles the card.
  PanelWindow {
    id: outsideCatcher
    screen: root.targetScreen
    visible: root.settingsOpen && root.targetScreen !== null
    color: "transparent"

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    WlrLayershell.namespace: "coverchy-dismiss"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: root.settingsOpen = false
    }
  }

  // Separate window so the widget's own input mask and size stay untouched.
  // Always on the overlay layer: it has to be usable even when the widget
  // itself lives on the background layer.
  PanelWindow {
    id: settingsWindow
    screen: root.targetScreen
    visible: root.settingsOpen && root.targetScreen !== null
    color: "transparent"
    implicitWidth: settingsLoader.item ? settingsLoader.item.implicitWidth : 720
    implicitHeight: settingsLoader.item ? settingsLoader.item.implicitHeight : 700

    // No anchors: the layer shell centers the window on the screen, away from
    // the widget in its corner.

    WlrLayershell.namespace: "coverchy-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    // Keyboard only while recording a shortcut. Like the shell's KeyboardPanel:
    // a short Exclusive prime takes the focus on a surface that is already
    // mapped, then OnDemand, so clicks outside still reach the catcher.
    WlrLayershell.keyboardFocus: !root.recordingShortcut ? WlrKeyboardFocus.None
      : focusPrime.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    Timer {
      id: focusPrime
      interval: 150
    }
    Connections {
      target: root
      function onRecordingShortcutChanged() { if (root.recordingShortcut) focusPrime.restart() }
    }
    exclusionMode: ExclusionMode.Ignore

    Loader {
      id: settingsLoader
      anchors.fill: parent
      active: settingsWindow.visible
      source: Qt.resolvedUrl("SettingsPanel.qml")
    }

    Binding { target: settingsLoader.item; property: "sizeName"; value: root.sizeName; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "theme"; value: root.config.theme; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "textAlign"; value: root.config.textAlign; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "fontFamily"; value: root.config.fontFamily; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "diagnosticsCopied"; value: root.diagnosticsCopied; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "showProgress"; value: root.config.showProgress; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "fontSize"; value: root.config.fontSize; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "accentColor"; value: root.config.accentColor; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "colorMode"; value: root.config.colorMode; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "corner"; value: root.config.corner; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "layerMode"; value: root.config.layer; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "sizePx"; value: root.config.size; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "shadow"; value: root.config.shadow; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "dimWhenPaused"; value: root.config.dimWhenPaused; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "monitor"; value: root.config.monitor; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "marginPx"; value: root.config.margin; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "avoidBar"; value: root.config.avoidBar; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "hideInFullscreen"; value: root.config.hideInFullscreen; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "screens"; value: Quickshell.screens.map(function (s) { return s.name }); when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "shortcuts"; value: root.config.shortcuts; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "shortcutActions"; value: MprisPlayerModel.SHORTCUT_ACTIONS; when: settingsLoader.status === Loader.Ready }
    Binding { target: settingsLoader.item; property: "shortcutNotice"; value: root.settingsNotice; when: settingsLoader.status === Loader.Ready }

    Connections {
      target: settingsLoader.item
      function onChanged(key, value) { root.saveSetting(key, value) }
      function onCloseRequested() { root.settingsOpen = false }
      function onDiagnosticsRequested() { diagnoseProcess.running = true }
      // A recorded combo: refuse it when Hyprland already uses it, otherwise
      // save it (applyConfig then syncs the binds).
      function onShortcutRecorded(action, combo) {
        var taken = root.findConflict(action, combo)
        if (taken !== "") {
          root.settingsNotice = "Hyprland ya usa esa combinación (" + taken + ")"
          return
        }
        var next = Object.assign({}, root.config.shortcuts)
        next[action] = combo
        root.saveSetting("shortcuts", next)
      }
      function onRecordingChanged(recording) { root.recordingShortcut = recording }
      function onShortcutRemoved(action) {
        var next = Object.assign({}, root.config.shortcuts)
        delete next[action]
        root.saveSetting("shortcuts", next)
      }
    }
  }
}
