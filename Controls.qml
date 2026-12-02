import QtQuick
import qs.Commons

// Hover-revealed prev / play-pause / next row. Loaded by a theme with
// setSource(url, { theme: root, hover: <its HoverHandler> }); reads the
// theme's playing/canNext/canPrev and calls its Requested() signals.
Item {
  id: root
  property Item theme: null
  property HoverHandler hover: null
  readonly property bool shown: root.hover.hovered
  readonly property bool playing: root.theme.playing
  readonly property bool canNext: root.theme.canNext
  readonly property bool canPrev: root.theme.canPrev
  function playPauseRequested() { root.theme.playPauseRequested() }
  function nextRequested() { root.theme.nextRequested() }
  function previousRequested() { root.theme.previousRequested() }

  readonly property color ink: "#f5ead6"

  implicitWidth: row.implicitWidth
  implicitHeight: 44
  opacity: shown ? 1 : 0
  // Shrink the row on small artwork (64 px minimum) so it stays inside it.
  scale: (shown ? 1 : 0.97) * Math.min(1, root.theme.discSize / 150)
  visible: opacity > 0.01

  Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
  Behavior on scale {
    NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 8

    Item {
      width: 36
      height: 44
      opacity: root.canPrev ? 1 : 0.35

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰒮"
        font.pixelSize: 22
        color: root.ink
      }

      MouseArea {
        anchors.fill: parent
        enabled: root.canPrev
        cursorShape: root.canPrev ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.previousRequested()
      }
    }

    Item {
      width: 40
      height: 44

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: root.playing ? "󰏤" : "󰐊"
        font.pixelSize: 26
        color: root.ink
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.playPauseRequested()
      }
    }

    Item {
      width: 36
      height: 44
      opacity: root.canNext ? 1 : 0.35

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰒭"
        font.pixelSize: 22
        color: root.ink
      }

      MouseArea {
        anchors.fill: parent
        enabled: root.canNext
        cursorShape: root.canNext ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.nextRequested()
      }
    }
  }
}
