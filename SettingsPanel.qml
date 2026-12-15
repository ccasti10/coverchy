import QtQuick
import qs.Commons
import qs.Commons as Commons
import "MprisPlayerModel.js" as Model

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

  // The action being recorded (""). Coverchy.qml owns the recording itself
  // (submap, timeout, Escape): when it ends there, the row stops too.
  property string recordingAction: ""
  property bool recordingActive: false
  property string shortcutNotice: ""
  onRecordingActionChanged: root.recordingChanged(recordingAction !== "")
  onRecordingActiveChanged: if (!recordingActive) recordingAction = ""
  onSectionChanged: recordingAction = ""
  readonly property color errorColor: Commons.Color.urgent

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

  // The current Omarchy theme's popup colors, live.
  readonly property color bg: Commons.Color.popups.background
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color accentInk: Commons.Color.background
  readonly property int sidebarWidth: 176
  readonly property int gap: 10

  // Sidebar section on screen. Window state only, not saved.
  property string section: "theme"
  readonly property var sections: [
    { id: "theme", label: "Tema", icon: 0xF03D8 },
    { id: "artwork", label: "Carátula", icon: 0xF02E9 },
    { id: "text", label: "Texto", icon: 0xF0B34 },
    { id: "position", label: "Posición", icon: 0xF004C },
    { id: "display", label: "Pantalla", icon: 0xF0379 },
    { id: "shortcuts", label: "Atajos", icon: 0xF030C },
    { id: "help", label: "Ayuda", icon: 0xF02D7 }
  ]

  readonly property var shortcutLabels: Model.SHORTCUT_LABELS

  // A key event as a combo for hyprctl: "SUPER + SHIFT + M". Letters, digits
  // and F1-F24 only; "" for a lone modifier or any other key.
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
        font.pixelSize: 16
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
          font.pixelSize: 22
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
                { value: "cassette", label: "Casete" },
                { value: "turntable", label: "Tocadiscos" },
                { value: "polaroid", label: "Polaroid" },
                { value: "glass", label: "Cristal" }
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

        // ── Carátula ──────────────────────────────────────────
        Card {
          id: sizeCard
          title: "Tamaño"
          visible: root.section === "artwork"
          Segmented {
            width: sizeCard.innerWidth
            value: root.sizeName
            options: [
              { value: "s", label: "S" },
              { value: "m", label: "M" },
              { value: "l", label: "L" },
              { value: "xl", label: "XL" }
            ]
            onPicked: (v) => root.changed("size", v)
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
          Segmented {
            width: shadowCard.innerWidth
            value: root.shadow
            options: [
              { value: "none", label: "Ninguna" },
              { value: "subtle", label: "Sutil" },
              { value: "regular", label: "Normal" },
              { value: "deep", label: "Profunda" }
            ]
            onPicked: (v) => root.changed("shadow", v)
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
          Segmented {
            width: alignCard.innerWidth
            value: root.textAlign
            options: [
              { value: "left", label: "Izquierda" },
              { value: "center", label: "Centro" },
              { value: "right", label: "Derecha" }
            ]
            onPicked: (v) => root.changed("textAlign", v)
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
          Segmented {
            width: cornerCard.innerWidth
            value: root.corner
            options: [
              { value: "top-left", label: "↖ Arriba izq." },
              { value: "top-right", label: "↗ Arriba der." },
              { value: "bottom-left", label: "↙ Abajo izq." },
              { value: "bottom-right", label: "↘ Abajo der." }
            ]
            onPicked: (v) => root.changed("corner", v)
          }
        }

        Card {
          id: layerCard
          title: "Capa"
          visible: root.section === "position"
          Segmented {
            width: layerCard.innerWidth
            value: root.layerMode
            options: [
              { value: "overlay", label: "Sobre ventanas" },
              { value: "background", label: "Como fondo" }
            ]
            onPicked: (v) => root.changed("layer", v)
          }
        }

        Card {
          id: marginCard
          title: "Margen"
          visible: root.section === "position"
          SliderRow {
            width: marginCard.innerWidth
            label: ""
            suffix: " px"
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

        // ── Pantalla ──────────────────────────────────────────
        Card {
          id: monitorCard
          title: "Monitor"
          visible: root.section === "display"
          Segmented {
            width: monitorCard.innerWidth
            value: root.monitor
            options: [{ value: "", label: "Primero" }, { value: "focused", label: "Monitor activo" }]
              .concat(root.screens.map(function (name) { return { value: name, label: name } }))
            onPicked: (v) => root.changed("monitor", v)
          }
        }

        Card {
          id: integrationCard
          title: "Integración"
          visible: root.section === "display"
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
            text: "Ocultar en pantalla completa solo actúa con la capa «Sobre ventanas» (sección Posición)."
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
            text: "Pulsa Grabar y luego la combinación; Coverchy la activa en Hyprland al momento. Mientras grabas, los atajos de Hyprland se pausan: una combinación que ya existe se rechaza y no se reemplaza. Esc cancela."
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
              refused: root.recordingAction === modelData && root.shortcutNotice !== ""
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
            color: root.errorColor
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
            text: "Copia al portapapeles un informe de diagnóstico: versiones, tus ajustes de Coverchy, reproductores activos y avisos recientes del shell, sin títulos de canciones y con tu carpeta personal como ~. Revísalo antes de pegarlo en un issue de GitHub."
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

  // A flat section (mockup A): a small caps title, its controls, and a thin
  // line under it. Children go into its column.
  component Card: Item {
    id: card
    property string title: ""
    readonly property real innerWidth: width
    default property alias content: body.data
    width: parent ? parent.width : 0
    height: visible ? body.y + body.implicitHeight + 22 : 0

    Text {
      textFormat: Text.PlainText
      visible: card.title !== ""
      text: card.title.toUpperCase()
      color: root.ink
      opacity: 0.55
      font.bold: true
      font.letterSpacing: 1.4
      font.pixelSize: 11
    }

    Column {
      id: body
      y: card.title !== "" ? 22 : 0
      width: card.width
      spacing: 10
    }

    Rectangle {
      anchors.bottom: parent.bottom
      width: parent.width
      height: 1
      color: Qt.alpha(root.ink, 0.08)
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

    // Tocadiscos: the plinth, the record on the left, the arm on the right.
    Item {
      anchors.fill: parent
      visible: icon.kind === "turntable"

      Rectangle {
        anchors.centerIn: parent
        width: 42
        height: 34
        radius: 4
        color: "transparent"
        border.width: 2
        border.color: root.ink
      }

      Rectangle {
        x: 6
        y: 6
        width: 24
        height: 24
        radius: 12
        color: "transparent"
        border.width: 2
        border.color: root.ink

        Rectangle {
          anchors.centerIn: parent
          width: 6
          height: 6
          radius: 3
          color: root.ink
        }
      }

      Rectangle {
        x: 35
        y: 6
        width: 2
        height: 20
        rotation: 20
        transformOrigin: Item.Top
        color: root.ink
      }
    }

    // Polaroid: a tilted frame with a wide bottom margin.
    Rectangle {
      anchors.centerIn: parent
      visible: icon.kind === "polaroid"
      width: 28
      height: 34
      radius: 2
      rotation: -6
      color: root.ink

      Rectangle {
        x: 3
        y: 3
        width: 22
        height: 20
        color: root.bg
      }
    }

    // Cristal: a wide card with the cover on its left.
    Rectangle {
      anchors.centerIn: parent
      visible: icon.kind === "glass"
      width: 44
      height: 24
      radius: 6
      color: "transparent"
      border.width: 2
      border.color: root.ink

      Rectangle {
        x: 5
        y: 5
        width: 14
        height: 14
        radius: 2
        color: root.ink
      }

      Rectangle {
        x: 23
        y: 7
        width: 15
        height: 3
        radius: 1.5
        color: root.ink
        opacity: 0.7
      }

      Rectangle {
        x: 23
        y: 13
        width: 10
        height: 3
        radius: 1.5
        color: root.ink
        opacity: 0.45
      }
    }
  }

  // Label, a slider (accent-tinted track, light fill and knob) and the value
  // in an outlined box. Emits moved() once, on release, so coverchy.json is
  // written once per drag.
  component SliderRow: Item {
    id: slider
    property string label: ""
    property string suffix: ""
    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property real step: 1
    property bool dragging: false
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : value
    readonly property real fraction: Math.max(0, Math.min(1, (shown - minimum) / Math.max(0.0001, maximum - minimum)))
    signal moved(real value)
    height: 32

    Text {
      id: sliderLabel
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      visible: slider.label !== ""
      text: slider.label
      color: root.ink
      font.pixelSize: 14
    }

    Item {
      id: track
      anchors.left: slider.label !== "" ? sliderLabel.right : parent.left
      anchors.leftMargin: slider.label !== "" ? 14 : 0
      anchors.right: valueBox.left
      anchors.rightMargin: 18
      anchors.verticalCenter: parent.verticalCenter
      height: 22

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 5
        radius: 2.5
        color: Qt.alpha(root.accent, 0.3)
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * slider.fraction
        height: 5
        radius: 2.5
        color: root.ink
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width * slider.fraction - width / 2
        width: 16
        height: 16
        radius: 8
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
      width: 72
      height: 30
      radius: 7
      color: "transparent"
      border.width: 1
      border.color: Qt.alpha(root.ink, 0.2)
      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: String(Math.round(slider.shown)) + slider.suffix
        color: root.ink
        font.pixelSize: 13
      }
    }
  }

  // Label on the left, switch on the right (accent when on). Emits
  // toggled(newValue).
  component SwitchRow: Item {
    id: toggle
    property string label: ""
    property bool checked: false
    signal toggled(bool checked)
    height: 34

    Text {
      textFormat: Text.PlainText
      anchors.left: parent.left
      anchors.right: switchTrack.left
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: toggle.label
      color: root.ink
      font.pixelSize: 14
    }

    Rectangle {
      id: switchTrack
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 46
      height: 24
      radius: 12
      color: toggle.checked ? root.accent : Qt.alpha(root.ink, 0.2)
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: toggle.checked ? parent.width - width - 3 : 3
        width: 18
        height: 18
        radius: 9
        color: toggle.checked ? root.accentInk : root.ink
        Behavior on x { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: toggle.toggled(!toggle.checked)
    }
  }

  // Pick one of a few options (mockup A): a tinted rounded bar split in equal
  // parts, the chosen one filled with the accent. options: [{ value, label }].
  component Segmented: Rectangle {
    id: seg
    property var options: []
    property string value: ""
    signal picked(string value)
    height: 36
    radius: 9
    color: Qt.alpha(root.ink, 0.06)

    Row {
      anchors.fill: parent
      anchors.margins: 3
      Repeater {
        model: seg.options
        delegate: Rectangle {
          required property var modelData
          readonly property bool chosen: seg.value === modelData.value
          width: (seg.width - 6) / Math.max(1, seg.options.length)
          height: parent.height
          radius: 7
          color: chosen ? root.accent : Qt.alpha(root.ink, segArea.containsMouse ? 0.08 : 0)
          Behavior on color { ColorAnimation { duration: Style.duration(120) } }

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 8)
            elide: Text.ElideRight
            text: modelData.label
            color: parent.chosen ? root.accentInk : root.ink
            font.pixelSize: 13
          }

          MouseArea {
            id: segArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: seg.picked(modelData.value)
          }
        }
      }
    }
  }

  // One shortcut: its label, the combo in use, and Grabar / Quitar. While
  // `recording` it holds the keyboard focus and turns each key (with its
  // modifiers) into recorded(combo). Escape never gets here: the recording
  // submap handles it in Hyprland.
  component ShortcutRow: Row {
    id: row
    property string label: ""
    property string combo: ""
    property bool recording: false
    // The last combo pressed was refused: the box turns red.
    property bool refused: false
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
      color: row.refused ? Qt.alpha(root.errorColor, 0.18) : row.recording ? Qt.alpha(root.accent, 0.18) : Qt.alpha(root.ink, 0.07)
      border.width: row.refused ? 2 : 1
      border.color: row.refused ? root.errorColor : row.recording ? root.accent : Qt.alpha(root.ink, 0.12)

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
      // Coverchy.qml says why a combo is refused (no modifier, taken).
      var combo = root.comboFromEvent(event)
      if (combo !== "") row.recorded(combo)
    }
  }

  // Sidebar entry (mockup A): plain text, a soft fill and bold when selected.
  component SideItem: Rectangle {
    id: side
    property string icon: ""
    property string label: ""
    property bool selected: false
    signal clicked()
    width: parent ? parent.width : 0
    height: 30
    radius: 7
    color: selected ? Qt.alpha(root.ink, 0.12) : Qt.alpha(root.ink, sideArea.containsMouse ? 0.06 : 0)

    Text {
      textFormat: Text.PlainText
      x: 14
      anchors.verticalCenter: parent.verticalCenter
      text: side.label
      color: root.ink
      font.pixelSize: 14
    }

    MouseArea {
      id: sideArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: side.clicked()
    }
  }

  // Plain text button (mockup A): a soft filled rounded rectangle.
  component Chip: Rectangle {
    id: chip
    property string label: ""
    property bool selected: false
    signal clicked()
    height: 30
    radius: 7
    color: selected ? root.accent : Qt.alpha(root.ink, chipArea.containsMouse ? 0.14 : 0.08)
    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: chip.label
      color: chip.selected ? root.accentInk : root.ink
      font.pixelSize: 12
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
