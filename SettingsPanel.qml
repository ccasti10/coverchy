import QtQuick
import QtQuick.Effects
import qs.Commons

// Settings window opened with a right click on the widget, laid out like
// Sleeve's preferences: a section sidebar and titled cards with tiles, a
// slider and a switch. Pure view: current values come in, a change goes out
// through changed(key, value) and Coverchy.qml writes settings.json (the file
// watcher then feeds the new values back in).
Item {
  id: root
  property string sizeName: "m"
  property string theme: "vinyl"
  property string textAlign: "center"
  property string fontFamily: ""
  property int fontSize: 0
  property bool showProgress: true
  property string accentColor: "#d9482b"
  property bool diagnosticsCopied: false
  property string corner: "bottom-right"
  property string layerMode: "overlay"
  property int sizePx: 200
  property string shadow: "regular"
  property bool dimWhenPaused: false
  // Posición and Atajos: set by Coverchy.qml from the config.
  property string monitor: ""
  property int marginPx: 24
  property bool avoidBar: true
  property bool hideInFullscreen: true
  property var screens: []
  property var shortcuts: ({})
  property var shortcutActions: []
  signal shortcutRecorded(var action, string combo)
  signal shortcutRemoved(string action)
  signal recordingChanged(bool recording)

  // The action being recorded (""), and why a combo was refused (from
  // Coverchy.qml). A refused combo keeps the row recording; a saved one
  // changes `shortcuts`, which ends it.
  property string recordingAction: ""
  property string shortcutNotice: ""
  onRecordingActionChanged: root.recordingChanged(recordingAction !== "")
  onShortcutsChanged: recordingAction = ""
  onSectionChanged: recordingAction = ""

  signal changed(string key, var value)
  signal closeRequested()
  signal diagnosticsRequested()

  readonly property int effectiveFontSize: fontSize > 0 ? fontSize : Style.font.body
  property bool fontListOpen: false
  readonly property var fontFamilies: {
    var list = Qt.fontFamilies()
    var seen = {}
    var out = [""]
    for (var i = 0; i < list.length; i++) {
      var name = list[i]
      if (seen[name]) continue
      seen[name] = true
      out.push(name)
    }
    return out
  }

  // "classic": Sleeve's warm palette; "omarchy": the current Omarchy theme's
  // popup colors, live.
  property string colorMode: "classic"
  readonly property bool omarchyColors: colorMode === "omarchy"
  readonly property color bg: omarchyColors ? Color.popups.background : "#1b1714"
  readonly property color ink: omarchyColors ? Color.popups.text : "#f5ead6"
  readonly property color accent: omarchyColors ? Color.accent : "#ece4d3"
  readonly property color accentInk: omarchyColors ? Color.background : "#2a231d"
  readonly property int sidebarWidth: 176
  readonly property int gap: 10

  // Sidebar section on screen. Window state only, not saved.
  property string section: "theme"
  readonly property var sections: [
    { id: "theme", label: "Tema", icon: 0xF03D8 },
    { id: "artwork", label: "Carátula", icon: 0xF02E9 },
    { id: "text", label: "Texto", icon: 0xF0B34 },
    { id: "position", label: "Posición", icon: 0xF004C },
    { id: "shortcuts", label: "Atajos", icon: 0xF030C },
    { id: "help", label: "Ayuda", icon: 0xF02D7 }
  ]

  // The action names of coverchy.json, as the Atajos card labels them.
  readonly property var shortcutLabels: ({
    toggle: "Mostrar u ocultar",
    settings: "Ajustes",
    playPause: "Reproducir / pausa",
    next: "Pista siguiente",
    previous: "Pista anterior",
    openPlayer: "Traer reproductor",
    cycleTheme: "Siguiente estilo",
    toggleLayer: "Cambiar de capa"
  })

  // A key event as a combo for hyprctl: "SUPER + SHIFT + M". Letters, digits
  // and F1-F24 only; "" for a lone modifier or any other key. A key alone
  // gives a combo sanitizeKeyCombo refuses, so it is not saved.
  function comboFromEvent(event) {
    var key = event.key
    var name = ""
    if (key >= Qt.Key_A && key <= Qt.Key_Z) name = String.fromCharCode(key)
    else if (key >= Qt.Key_0 && key <= Qt.Key_9) name = String.fromCharCode(key)
    else if (key >= Qt.Key_F1 && key <= Qt.Key_F24) name = "F" + (key - Qt.Key_F1 + 1)
    if (name === "") return ""
    var parts = []
    if (event.modifiers & Qt.MetaModifier) parts.push("SUPER")
    if (event.modifiers & Qt.ControlModifier) parts.push("CTRL")
    if (event.modifiers & Qt.AltModifier) parts.push("ALT")
    if (event.modifiers & Qt.ShiftModifier) parts.push("SHIFT")
    return parts.join(" + ") + (parts.length > 0 ? " + " : "") + name
  }

  function glyph(codePoint) { return String.fromCodePoint(codePoint) }
  function tileWidth(total, columns) { return (total - root.gap * (columns - 1)) / columns }
  function sectionLabel(id) {
    for (var i = 0; i < root.sections.length; i++)
      if (root.sections[i].id === id) return root.sections[i].label
    return ""
  }

  // Tall enough for the longest section (Texto with the font list open), so
  // the page normally needs no scrolling.
  implicitWidth: 720
  implicitHeight: 700

  Rectangle {
    id: frame
    anchors.fill: parent
    radius: 14
    color: root.bg
    border.width: 1
    border.color: Qt.alpha(root.ink, 0.18)

    // Swallow clicks on empty areas so they do not reach the catcher behind.
    MouseArea { anchors.fill: parent }

    Column {
      id: sidebar
      x: 12
      y: 16
      width: root.sidebarWidth - 24
      spacing: 4

      Text {
        textFormat: Text.PlainText
        leftPadding: 10
        bottomPadding: 12
        text: "Coverchy"
        color: root.ink
        font.bold: true
        font.pixelSize: Style.font.body + 2
      }

      Repeater {
        model: root.sections
        delegate: SideItem {
          required property var modelData
          icon: root.glyph(modelData.icon)
          label: modelData.label
          selected: root.section === modelData.id
          onClicked: root.section = modelData.id
        }
      }
    }

    Rectangle {
      x: root.sidebarWidth
      width: 1
      height: parent.height
      color: Qt.alpha(root.ink, 0.10)
    }

    Flickable {
      id: pageView
      x: root.sidebarWidth + 1
      width: parent.width - x
      height: parent.height
      contentWidth: width
      contentHeight: page.implicitHeight + 40
      flickableDirection: Flickable.VerticalFlick
      // Only scroll when the page does not fit: otherwise a small drag while
      // clicking would scroll it and swallow the click, and the wheel at the
      // end of the font list would move the whole page.
      interactive: contentHeight > height
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: page
        x: 20
        y: 16
        width: pageView.width - 40
        spacing: 14

        Text {
          textFormat: Text.PlainText
          height: 30
          verticalAlignment: Text.AlignVCenter
          text: root.sectionLabel(root.section)
          color: root.ink
          font.bold: true
          font.pixelSize: Style.font.body + 6
        }

        // ── Tema ──────────────────────────────────────────────
        Card {
          id: themeCard
          title: "Estilo"
          visible: root.section === "theme"
          Grid {
            columns: 3
            spacing: root.gap
            Repeater {
              model: [
                { value: "vinyl", label: "Vinilo lateral" },
                { value: "vinyl-up", label: "Vinilo arriba" },
                { value: "vinyl-disc", label: "Disco" },
                { value: "cover", label: "Carátula" },
                { value: "cd", label: "CD" },
                { value: "cassette", label: "Casete" }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(themeCard.innerWidth, 3)
                label: modelData.label
                selected: root.theme === modelData.value
                onClicked: root.changed("theme", modelData.value)
                ThemeIcon { anchors.centerIn: parent; kind: modelData.value }
              }
            }
          }
        }

        Card {
          id: paletteCard
          title: "Paleta"
          visible: root.section === "theme"
          Row {
            spacing: root.gap
            Repeater {
              model: [
                { value: "classic", label: "Clásica" },
                { value: "omarchy", label: "Omarchy" }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(paletteCard.innerWidth, 2)
                label: modelData.label
                selected: root.colorMode === modelData.value
                onClicked: root.changed("colorMode", modelData.value)
                // Background, text and accent of the palette.
                Row {
                  anchors.centerIn: parent
                  spacing: 6
                  Repeater {
                    model: modelData.value === "omarchy" ? [Color.popups.background, Color.popups.text, Color.accent] : ["#1b1714", "#f5ead6", "#d9482b"]
                    delegate: Rectangle {
                      required property color modelData
                      width: 18
                      height: 18
                      radius: 9
                      color: modelData
                      border.width: 1
                      border.color: Qt.alpha(root.ink, 0.3)
                    }
                  }
                }
              }
            }
          }
        }

        Card {
          title: "Color de la franja"
          visible: root.section === "theme" && root.theme === "cassette"
          Row {
            spacing: 10
            Repeater {
              model: ["#d9482b", "#2f5bd8", "#e8a317", "#2f9e6b", "#e0568c", "#e9e4d8"]
              delegate: Rectangle {
                required property string modelData
                width: 30
                height: 30
                radius: 15
                color: modelData
                border.width: root.accentColor === modelData ? 2 : 1
                border.color: root.accentColor === modelData ? root.ink : Qt.alpha(root.ink, 0.25)
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.changed("accentColor", parent.modelData)
                }
              }
            }
          }
        }

        // ── Carátula ──────────────────────────────────────────
        Card {
          id: sizeCard
          title: "Tamaño"
          visible: root.section === "artwork"
          Row {
            spacing: root.gap
            Repeater {
              model: [
                { value: "s", label: "S", px: 15 },
                { value: "m", label: "M", px: 20 },
                { value: "l", label: "L", px: 26 },
                { value: "xl", label: "XL", px: 32 }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(sizeCard.innerWidth, 4)
                selected: root.sizeName === modelData.value
                onClicked: root.changed("size", modelData.value)
                Text {
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: modelData.label
                  color: root.ink
                  font.bold: true
                  font.pixelSize: modelData.px
                }
              }
            }
          }

          SliderRow {
            width: sizeCard.innerWidth
            label: "Píxeles"
            minimum: 64
            maximum: 320
            value: root.sizePx
            onMoved: (value) => root.changed("size", value)
          }
        }

        Card {
          id: shadowCard
          title: "Sombra"
          visible: root.section === "artwork"
          Row {
            spacing: root.gap
            Repeater {
              model: [
                { value: "none", label: "Ninguna", strength: 0 },
                { value: "subtle", label: "Sutil", strength: 0.5 },
                { value: "regular", label: "Normal", strength: 1 },
                { value: "deep", label: "Profunda", strength: 1.6 }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(shadowCard.innerWidth, 4)
                label: modelData.label
                selected: root.shadow === modelData.value
                onClicked: root.changed("shadow", modelData.value)
                // A small square drawn with the shadow this level gives.
                Rectangle {
                  anchors.centerIn: parent
                  width: 24
                  height: 24
                  radius: 3
                  color: root.ink
                  layer.enabled: true
                  layer.effect: MultiEffect {
                    shadowEnabled: modelData.strength > 0
                    shadowColor: "#000000"
                    shadowOpacity: Math.min(1, 0.5 * modelData.strength)
                    shadowBlur: modelData.strength > 1 ? 1 : 0.8
                    shadowVerticalOffset: 3
                  }
                }
              }
            }
          }
        }

        Card {
          id: dimCard
          title: "Pausa"
          visible: root.section === "artwork"
          SwitchRow {
            width: dimCard.innerWidth
            label: "Atenuar al pausar"
            checked: root.dimWhenPaused
            onToggled: (checked) => root.changed("dimWhenPaused", checked)
          }
        }

        // ── Texto ─────────────────────────────────────────────
        Card {
          id: alignCard
          title: "Alineación"
          visible: root.section === "text"
          Row {
            spacing: root.gap
            Repeater {
              model: [
                { value: "left", label: "Izquierda", icon: 0xF0262 },
                { value: "center", label: "Centro", icon: 0xF0260 },
                { value: "right", label: "Derecha", icon: 0xF0263 }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(alignCard.innerWidth, 3)
                label: modelData.label
                icon: root.glyph(modelData.icon)
                selected: root.textAlign === modelData.value
                onClicked: root.changed("textAlign", modelData.value)
              }
            }
          }
        }

        Card {
          id: fontCard
          title: "Fuente"
          visible: root.section === "text"

          Chip {
            width: fontCard.innerWidth
            label: (root.fontFamily !== "" ? root.fontFamily : "Por defecto") + (root.fontListOpen ? "  ▴" : "  ▾")
            onClicked: root.fontListOpen = !root.fontListOpen
          }

          Rectangle {
            width: fontCard.innerWidth
            height: 160
            radius: 8
            color: Qt.alpha(root.ink, 0.05)
            visible: root.fontListOpen
            clip: true

            ListView {
              anchors.fill: parent
              anchors.margins: 4
              model: root.fontFamilies
              clip: true
              boundsBehavior: Flickable.StopAtBounds
              // Open the list on the font in use.
              onVisibleChanged: if (visible) positionViewAtIndex(Math.max(0, root.fontFamilies.indexOf(root.fontFamily)), ListView.Center)
              delegate: Rectangle {
                required property string modelData
                width: ListView.view.width
                height: 26
                radius: 6
                readonly property bool current: modelData === root.fontFamily
                color: current ? root.accent : Qt.alpha(root.ink, rowArea.containsMouse ? 0.12 : 0)
                Text {
                  textFormat: Text.PlainText
                  anchors.verticalCenter: parent.verticalCenter
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.leftMargin: 8
                  anchors.rightMargin: 8
                  elide: Text.ElideRight
                  text: modelData !== "" ? modelData : "Por defecto"
                  color: parent.current ? root.accentInk : root.ink
                  font.family: modelData !== "" ? modelData : Style.font.family
                  font.pixelSize: Style.font.caption + 1
                }
                MouseArea {
                  id: rowArea
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.changed("fontFamily", modelData)
                }
              }
            }
          }

          SliderRow {
            width: fontCard.innerWidth
            label: "Tamaño"
            minimum: 8
            maximum: 32
            value: root.effectiveFontSize
            onMoved: (value) => root.changed("fontSize", value)
          }

          Chip {
            width: 120
            visible: root.fontSize > 0
            label: "Por defecto"
            onClicked: root.changed("fontSize", 0)
          }
        }

        Card {
          id: progressCard
          visible: root.section === "text"
          SwitchRow {
            width: progressCard.innerWidth
            label: "Mostrar barra de progreso"
            checked: root.showProgress
            onToggled: (checked) => root.changed("showProgress", checked)
          }
        }

        // ── Posición ──────────────────────────────────────────
        Card {
          id: cornerCard
          title: "Esquina"
          visible: root.section === "position"
          Grid {
            columns: 4
            spacing: root.gap
            Repeater {
              model: [
                { value: "top-left", label: "Arriba izq.", icon: 0xF005B },
                { value: "top-right", label: "Arriba der.", icon: 0xF005C },
                { value: "bottom-left", label: "Abajo izq.", icon: 0xF0042 },
                { value: "bottom-right", label: "Abajo der.", icon: 0xF0043 }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(cornerCard.innerWidth, 4)
                label: modelData.label
                icon: root.glyph(modelData.icon)
                selected: root.corner === modelData.value
                onClicked: root.changed("corner", modelData.value)
              }
            }
          }
        }

        Card {
          id: layerCard
          title: "Capa"
          visible: root.section === "position"
          Row {
            spacing: root.gap
            Repeater {
              model: [
                { value: "overlay", label: "Sobre ventanas", icon: 0xF0328 },
                { value: "background", label: "Como fondo", icon: 0xF0379 }
              ]
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(layerCard.innerWidth, 2)
                label: modelData.label
                icon: root.glyph(modelData.icon)
                selected: root.layerMode === modelData.value
                onClicked: root.changed("layer", modelData.value)
              }
            }
          }
        }

        Card {
          id: monitorCard
          title: "Monitor"
          visible: root.section === "position"
          Grid {
            columns: 3
            spacing: root.gap
            Repeater {
              model: [{ value: "", label: "Primero" }, { value: "focused", label: "Monitor activo" }].concat(root.screens.map(function (name) { return { value: name, label: name } }))
              delegate: Tile {
                required property var modelData
                width: root.tileWidth(monitorCard.innerWidth, 3)
                label: modelData.label
                icon: root.glyph(0xF0379)
                selected: root.monitor === modelData.value
                onClicked: root.changed("monitor", modelData.value)
              }
            }
          }
        }

        Card {
          id: marginCard
          title: "Margen"
          visible: root.section === "position"
          SliderRow {
            width: marginCard.innerWidth
            label: "Píxeles"
            minimum: 0
            maximum: 200
            value: root.marginPx
            onMoved: (value) => root.changed("margin", value)
          }
          Chip {
            width: 190
            label: "Gap de Omarchy: " + Style.gapsOut + " px"
            onClicked: root.changed("margin", Style.gapsOut)
          }
        }

        Card {
          id: integrationCard
          title: "Integración"
          visible: root.section === "position"
          SwitchRow {
            width: integrationCard.innerWidth
            label: "Evitar la barra de Omarchy"
            checked: root.avoidBar
            onToggled: (checked) => root.changed("avoidBar", checked)
          }
          SwitchRow {
            width: integrationCard.innerWidth
            label: "Ocultar en pantalla completa"
            checked: root.hideInFullscreen
            onToggled: (checked) => root.changed("hideInFullscreen", checked)
          }
          Text {
            textFormat: Text.PlainText
            width: integrationCard.innerWidth
            wrapMode: Text.WordWrap
            visible: root.layerMode !== "overlay"
            text: "Se oculta solo en la capa «Sobre ventanas»."
            color: root.ink
            opacity: 0.6
            font.pixelSize: Style.font.caption
          }
        }

        // ── Atajos ────────────────────────────────────────────
        Card {
          id: shortcutsCard
          title: "Atajos de teclado"
          visible: root.section === "shortcuts"
          Text {
            textFormat: Text.PlainText
            width: shortcutsCard.innerWidth
            wrapMode: Text.WordWrap
            text: "Pulsa Grabar y luego la combinación; Coverchy la activa en Hyprland al momento. Una combinación que Hyprland ya usa no llega a esta ventana: elige una libre. Esc cancela."
            color: root.ink
            opacity: 0.7
            font.pixelSize: Style.font.caption + 1
          }
          Repeater {
            model: root.shortcutActions
            delegate: ShortcutRow {
              required property string modelData
              width: shortcutsCard.innerWidth
              label: root.shortcutLabels[modelData] || modelData
              combo: root.shortcuts[modelData] || ""
              recording: root.recordingAction === modelData
              onRecord: root.recordingAction = modelData
              onCancelRecord: root.recordingAction = ""
              onRecorded: (combo) => root.shortcutRecorded(modelData, combo)
              onRemove: root.shortcutRemoved(modelData)
            }
          }
          Text {
            textFormat: Text.PlainText
            width: shortcutsCard.innerWidth
            wrapMode: Text.WordWrap
            visible: root.shortcutNotice !== ""
            text: root.shortcutNotice
            color: root.accent
            font.pixelSize: Style.font.caption + 1
          }
        }

        // ── Ayuda ─────────────────────────────────────────────
        Card {
          id: issueCard
          title: "Informar un problema"
          visible: root.section === "help"
          Text {
            textFormat: Text.PlainText
            width: issueCard.innerWidth
            wrapMode: Text.WordWrap
            text: "Copia al portapapeles un informe de diagnóstico (sin títulos de canciones ni datos personales) listo para pegar en un issue de GitHub."
            color: root.ink
            opacity: 0.75
            font.pixelSize: Style.font.caption + 1
          }
          Chip {
            width: 220
            label: root.diagnosticsCopied ? "Diagnóstico copiado ✓" : root.glyph(0xF00E4) + "  Informar issue"
            onClicked: root.diagnosticsRequested()
          }
        }

        Card {
          id: aboutCard
          title: "Acerca de"
          visible: root.section === "help"
          Text {
            textFormat: Text.PlainText
            width: aboutCard.innerWidth
            wrapMode: Text.WordWrap
            text: "Coverchy · github.com/ccasti10/coverchy"
            color: root.ink
            opacity: 0.75
            font.pixelSize: Style.font.caption + 1
          }
        }
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.rightMargin: 16
      anchors.topMargin: 16
      text: root.glyph(0xF0156)
      color: root.ink
      opacity: closeArea.containsMouse ? 1 : 0.6
      font.pixelSize: 18
      MouseArea {
        id: closeArea
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.closeRequested()
      }
    }
  }

  // Titled group box. Children go into its column.
  component Card: Rectangle {
    id: card
    property string title: ""
    readonly property real innerWidth: width - 28
    default property alias content: body.data
    width: parent ? parent.width : 0
    height: body.implicitHeight + (title !== "" ? 50 : 28)
    radius: 12
    color: Qt.alpha(root.ink, 0.04)
    border.width: 1
    border.color: Qt.alpha(root.ink, 0.10)

    Text {
      textFormat: Text.PlainText
      x: 14
      y: 12
      visible: card.title !== ""
      text: card.title
      color: root.ink
      opacity: 0.7
      font.bold: true
      font.pixelSize: Style.font.caption + 1
    }

    Column {
      id: body
      x: 14
      y: card.title !== "" ? 38 : 14
      width: card.innerWidth
      spacing: 10
    }
  }

  // Selectable tile: a face with an icon (glyph text or any child item) and an
  // optional label under it, which turns into a pill when selected.
  component Tile: Item {
    id: tile
    property string icon: ""
    property string label: ""
    property bool selected: false
    default property alias art: artSlot.data
    signal clicked()
    height: label !== "" ? 96 : 66

    Rectangle {
      id: face
      width: parent.width
      height: 66
      radius: 10
      color: Qt.alpha(root.ink, area.containsMouse ? 0.10 : 0.06)
      border.width: tile.selected ? 2 : 1
      border.color: tile.selected ? root.accent : Qt.alpha(root.ink, 0.12)

      Item {
        id: artSlot
        anchors.centerIn: parent
        width: 44
        height: 36
      }

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        visible: tile.icon !== ""
        text: tile.icon
        color: root.ink
        font.pixelSize: 26
      }
    }

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: face.bottom
      anchors.topMargin: 6
      visible: tile.label !== ""
      width: Math.min(tile.width, tileLabel.implicitWidth + 16)
      height: 22
      radius: 11
      color: tile.selected ? root.accent : "transparent"

      Text {
        id: tileLabel
        textFormat: Text.PlainText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, tile.width - 8)
        elide: Text.ElideRight
        text: tile.label
        color: tile.selected ? root.accentInk : root.ink
        font.pixelSize: Style.font.caption
      }
    }

    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: tile.clicked()
    }
  }

  // Line drawing of a theme for its tile: sleeve and record, record only,
  // cover only, CD, or the cassette glyph.
  component ThemeIcon: Item {
    id: icon
    property string kind: ""
    readonly property bool hasRecord: kind === "vinyl" || kind === "vinyl-up" || kind === "vinyl-disc" || kind === "cd"
    readonly property bool hasSleeve: kind === "vinyl" || kind === "vinyl-up" || kind === "cover"
    width: 44
    height: 36

    Rectangle {
      visible: icon.hasRecord
      width: icon.kind === "vinyl-disc" || icon.kind === "cd" ? 32 : 26
      height: width
      radius: width / 2
      x: icon.kind === "vinyl" ? 17 : (icon.width - width) / 2
      y: icon.kind === "vinyl-up" ? 0 : (icon.height - height) / 2
      color: "transparent"
      border.width: 2
      border.color: root.ink

      Rectangle {
        anchors.centerIn: parent
        width: icon.kind === "cd" ? 9 : 6
        height: width
        radius: width / 2
        color: icon.kind === "cd" ? "transparent" : root.ink
        border.width: icon.kind === "cd" ? 2 : 0
        border.color: root.ink
      }
    }

    Rectangle {
      visible: icon.hasSleeve
      width: icon.kind === "cover" ? 32 : 24
      height: width
      radius: 3
      x: icon.kind === "vinyl" ? 1 : (icon.width - width) / 2
      // Low enough to leave the record's center visible above it.
      y: icon.kind === "vinyl-up" ? 16 : (icon.height - height) / 2
      color: root.ink
    }

    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      visible: icon.kind === "cassette"
      text: root.glyph(0xF09D4)
      color: root.ink
      font.pixelSize: 34
    }
  }

  // Label, draggable track and a box with the value. Emits moved() once, on
  // release, so settings.json is written once per drag.
  component SliderRow: Item {
    id: slider
    property string label: ""
    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property real step: 1
    property bool dragging: false
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : value
    readonly property real fraction: Math.max(0, Math.min(1, (shown - minimum) / Math.max(0.0001, maximum - minimum)))
    signal moved(real value)
    height: 30

    Text {
      id: sliderLabel
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      text: slider.label
      color: root.ink
      font.pixelSize: Style.font.caption + 1
    }

    Item {
      id: track
      anchors.left: sliderLabel.right
      anchors.leftMargin: 14
      anchors.right: valueBox.left
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      height: 22

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Qt.alpha(root.ink, 0.18)
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * slider.fraction
        height: 4
        radius: 2
        color: root.accent
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width * slider.fraction - width / 2
        width: 18
        height: 18
        radius: 9
        color: root.ink
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function valueAt(x) {
          var f = Math.max(0, Math.min(1, x / width))
          var v = slider.minimum + f * (slider.maximum - slider.minimum)
          return Math.round(v / slider.step) * slider.step
        }
        onPressed: (mouse) => { slider.dragging = true; slider.dragValue = valueAt(mouse.x) }
        onPositionChanged: (mouse) => { if (slider.dragging) slider.dragValue = valueAt(mouse.x) }
        onReleased: {
          slider.dragging = false
          slider.moved(slider.dragValue)
        }
        onCanceled: slider.dragging = false
      }
    }

    Rectangle {
      id: valueBox
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 52
      height: 26
      radius: 8
      color: Qt.alpha(root.ink, 0.08)
      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: String(Math.round(slider.shown))
        color: root.ink
        font.pixelSize: Style.font.caption + 1
      }
    }
  }

  // Switch with its label to the right. Emits toggled(newValue).
  component SwitchRow: Item {
    id: toggle
    property string label: ""
    property bool checked: false
    signal toggled(bool checked)
    height: 30

    Rectangle {
      id: switchTrack
      anchors.verticalCenter: parent.verticalCenter
      width: 42
      height: 24
      radius: 12
      color: toggle.checked ? root.accent : Qt.alpha(root.ink, 0.18)

      Rectangle {
        y: 3
        x: toggle.checked ? parent.width - width - 3 : 3
        width: 18
        height: 18
        radius: 9
        color: toggle.checked ? root.accentInk : root.ink
        Behavior on x { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.left: switchTrack.right
      anchors.leftMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: toggle.label
      color: root.ink
      font.pixelSize: Style.font.caption + 1
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: toggle.toggled(!toggle.checked)
    }
  }

  // One shortcut: its label, the combo in use, and Grabar / Quitar. While
  // `recording` it holds the keyboard focus and turns the first key with at
  // least one modifier into recorded(combo). Escape cancels.
  component ShortcutRow: Row {
    id: row
    property string label: ""
    property string combo: ""
    property bool recording: false
    signal record()
    signal cancelRecord()
    signal recorded(string combo)
    signal remove()
    spacing: 8
    height: 32
    onRecordingChanged: if (recording) forceActiveFocus()

    Text {
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      width: row.width - comboBox.width - 2 * 80 - 3 * row.spacing
      elide: Text.ElideRight
      text: row.label
      color: root.ink
      font.pixelSize: Style.font.caption + 1
    }

    Rectangle {
      id: comboBox
      width: 150
      height: 28
      anchors.verticalCenter: parent.verticalCenter
      radius: 8
      color: row.recording ? Qt.alpha(root.accent, 0.18) : Qt.alpha(root.ink, 0.07)
      border.width: 1
      border.color: row.recording ? root.accent : Qt.alpha(root.ink, 0.12)

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 12)
        elide: Text.ElideRight
        text: row.recording ? "Pulsa la combinación…" : (row.combo !== "" ? row.combo : "Sin atajo")
        color: root.ink
        opacity: row.recording || row.combo !== "" ? 1 : 0.5
        font.pixelSize: Style.font.caption
      }
    }

    Chip {
      width: 80
      anchors.verticalCenter: parent.verticalCenter
      label: row.recording ? "Cancelar" : "Grabar"
      onClicked: row.recording ? row.cancelRecord() : row.record()
    }

    Chip {
      width: 80
      anchors.verticalCenter: parent.verticalCenter
      opacity: row.combo !== "" ? 1 : 0
      enabled: row.combo !== ""
      label: "Quitar"
      onClicked: row.remove()
    }

    Keys.onPressed: function (event) {
      if (!row.recording) return
      event.accepted = true
      if (event.key === Qt.Key_Escape) { row.cancelRecord(); return }
      var combo = root.comboFromEvent(event)
      if (combo.indexOf(" + ") !== -1) row.recorded(combo)
    }
  }

  // Sidebar entry: icon and label, highlighted when selected.
  component SideItem: Rectangle {
    id: side
    property string icon: ""
    property string label: ""
    property bool selected: false
    signal clicked()
    width: parent ? parent.width : 0
    height: 36
    radius: 8
    color: selected ? Qt.alpha(root.ink, 0.12) : Qt.alpha(root.ink, sideArea.containsMouse ? 0.06 : 0)

    Text {
      textFormat: Text.PlainText
      x: 10
      anchors.verticalCenter: parent.verticalCenter
      text: side.icon
      color: root.ink
      font.pixelSize: 18
    }

    Text {
      textFormat: Text.PlainText
      x: 38
      anchors.verticalCenter: parent.verticalCenter
      text: side.label
      color: root.ink
      font.bold: side.selected
      font.pixelSize: Style.font.body
    }

    MouseArea {
      id: sideArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: side.clicked()
    }
  }

  // Plain text button (font list toggle, reset, report).
  component Chip: Rectangle {
    id: chip
    property string label: ""
    property bool selected: false
    signal clicked()
    height: 32
    radius: 8
    color: selected ? root.accent : Qt.alpha(root.ink, chipArea.containsMouse ? 0.14 : 0.07)
    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: chip.label
      color: chip.selected ? root.accentInk : root.ink
      font.pixelSize: Style.font.caption
    }
    MouseArea {
      id: chipArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: chip.clicked()
    }
  }
}
