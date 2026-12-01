import QtQuick
import qs.Commons

// Small settings card opened with a right click on the widget. Pure view:
// current values come in, a change goes out through changed(key, value) and
// Coverchy.qml writes settings.json (the file watcher then feeds the new
// values back in).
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
  property string corner: "bottom-right"
  property string layerMode: "overlay"

  signal changed(string key, var value)
  signal closeRequested()
  signal diagnosticsRequested()

  readonly property color bg: "#1b1714"
  readonly property color ink: "#f5ead6"
  readonly property color accent: "#ece4d3"
  readonly property color accentInk: "#2a231d"

  implicitWidth: 280
  implicitHeight: card.implicitHeight

  Rectangle {
    id: card
    anchors.fill: parent
    implicitHeight: column.implicitHeight + 32
    radius: 14
    color: root.bg
    border.width: 1
    border.color: Qt.alpha(root.ink, 0.18)

    // Swallow clicks on empty card area.
    MouseArea { anchors.fill: parent }

    Column {
      id: column
      x: 16
      y: 16
      width: parent.width - 32
      spacing: 14

      Item {
        width: parent.width
        height: 22
        Text {
          textFormat: Text.PlainText
          text: "Coverchy"
          color: root.ink
          font.bold: true
          font.pixelSize: Style.font.body
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          textFormat: Text.PlainText
          text: "󰅖"
          color: root.ink
          opacity: closeArea.containsMouse ? 1 : 0.6
          font.pixelSize: 18
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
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

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Tema"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Grid {
          columns: 2
          spacing: 6
          Repeater {
            model: [
              { value: "vinyl", label: "Vinilo lateral" },
              { value: "vinyl-up", label: "Vinilo arriba" },
              { value: "vinyl-disc", label: "Vinyl" },
              { value: "cover", label: "Cover" },
              { value: "cd", label: "CD" },
              { value: "cassette", label: "Casete" }
            ]
            delegate: Chip {
              required property var modelData
              width: (column.width - 6) / 2
              label: modelData.label
              selected: root.theme === modelData.value
              onClicked: root.changed("theme", modelData.value)
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Tamaño"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Row {
          spacing: 6
          Repeater {
            model: [
              { value: "s", label: "S" },
              { value: "m", label: "M" },
              { value: "l", label: "L" },
              { value: "xl", label: "XL" }
            ]
            delegate: Chip {
              required property var modelData
              width: (column.width - 18) / 4
              label: modelData.label
              selected: root.sizeName === modelData.value
              onClicked: root.changed("size", modelData.value)
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Texto"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Row {
          spacing: 6
          Repeater {
            model: [
              { value: "left", label: "Izquierda" },
              { value: "center", label: "Centro" },
              { value: "right", label: "Derecha" }
            ]
            delegate: Chip {
              required property var modelData
              width: (column.width - 12) / 3
              label: modelData.label
              selected: root.textAlign === modelData.value
              onClicked: root.changed("textAlign", modelData.value)
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Fuente"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Chip {
          width: parent.width
          label: (root.fontFamily !== "" ? root.fontFamily : "Por defecto") + (root.fontListOpen ? "  ▴" : "  ▾")
          onClicked: root.fontListOpen = !root.fontListOpen
        }
        Rectangle {
          width: parent.width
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
        Row {
          spacing: 6
          Chip {
            width: 40
            label: "−"
            onClicked: root.changed("fontSize", Math.max(8, root.effectiveFontSize - 1))
          }
          Chip {
            width: column.width - 40 * 2 - 12
            label: "Tamaño " + root.effectiveFontSize
            selected: false
            onClicked: root.changed("fontSize", 0)
          }
          Chip {
            width: 40
            label: "+"
            onClicked: root.changed("fontSize", Math.min(32, root.effectiveFontSize + 1))
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        visible: root.theme === "cassette"
        Text {
          textFormat: Text.PlainText
          text: "Color de la franja"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Row {
          spacing: 8
          Repeater {
            model: ["#d9482b", "#2f5bd8", "#e8a317", "#2f9e6b", "#e0568c", "#e9e4d8"]
            delegate: Rectangle {
              required property string modelData
              width: 28
              height: 28
              radius: 14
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

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Barra de progreso"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Row {
          spacing: 6
          Chip {
            width: (column.width - 6) / 2
            label: "Mostrar"
            selected: root.showProgress
            onClicked: root.changed("showProgress", true)
          }
          Chip {
            width: (column.width - 6) / 2
            label: "Ocultar"
            selected: !root.showProgress
            onClicked: root.changed("showProgress", false)
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Esquina"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Grid {
          columns: 2
          spacing: 6
          Repeater {
            model: [
              { value: "top-left", label: "󰁛 Arriba izq." },
              { value: "top-right", label: "󰁜 Arriba der." },
              { value: "bottom-left", label: "󰁂 Abajo izq." },
              { value: "bottom-right", label: "󰁃 Abajo der." }
            ]
            delegate: Chip {
              required property var modelData
              width: (column.width - 6) / 2
              label: modelData.label
              selected: root.corner === modelData.value
              onClicked: root.changed("corner", modelData.value)
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: 6
        Text {
          textFormat: Text.PlainText
          text: "Posición"
          color: root.ink
          opacity: 0.7
          font.pixelSize: Style.font.caption
        }
        Row {
          spacing: 6
          Repeater {
            model: [
              { value: "overlay", label: "Sobre ventanas" },
              { value: "background", label: "Como fondo" }
            ]
            delegate: Chip {
              required property var modelData
              width: (column.width - 6) / 2
              label: modelData.label
              selected: root.layerMode === modelData.value
              onClicked: root.changed("layer", modelData.value)
            }
          }
        }
      }

      Chip {
        width: parent.width
        label: root.diagnosticsCopied ? "Diagnóstico copiado ✓" : "Informar issue"
        onClicked: root.diagnosticsRequested()
      }
    }
  }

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
