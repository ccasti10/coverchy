import QtQuick
import qs.Commons

// Speaker icon + slider for the player's own volume (MPRIS Volume).
// Hover-revealed and loaded like Controls.qml (theme + hover); reads the
// theme's volume/volumeSupported and calls its volumeRequested(value 0..1).
// Click the speaker to mute / restore, click or drag the track to set the
// level, wheel over it to nudge it.
Item {
  id: root
  property Item theme: null
  property HoverHandler hover: null
  // No room for it next to the controls on small artwork.
  readonly property bool shown: root.hover.hovered && root.theme.discSize >= 120
  readonly property real volume: root.theme.volume
  readonly property bool supported: root.theme.volumeSupported
  function volumeRequested(value) { root.theme.volumeRequested(value) }

  readonly property color ink: "#f5ead6"
  property real restoreVolume: 0.6
  property bool dragging: false
  property real dragValue: 0
  readonly property real level: dragging ? dragValue : volume

  implicitWidth: 120
  implicitHeight: 28
  opacity: shown && supported ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

  function clamp(v) { return Math.min(1, Math.max(0, v)) }

  Item {
    id: speaker
    width: 26
    height: parent.height

    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: root.level <= 0.001 ? "󰝟" : root.level < 0.34 ? "󰕿" : root.level < 0.67 ? "󰖀" : "󰕾"
      font.pixelSize: 18
      color: root.ink
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        if (root.volume > 0.001) {
          root.restoreVolume = root.volume
          root.volumeRequested(0)
        } else {
          root.volumeRequested(root.restoreVolume > 0.05 ? root.restoreVolume : 0.6)
        }
      }
    }
  }

  Item {
    id: track
    anchors.left: speaker.right
    anchors.right: parent.right
    anchors.rightMargin: 4
    height: parent.height

    // The shell's PanelSlider look: a 4 px track and a round knob.
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: 4
      radius: 2
      color: Qt.alpha(root.ink, 0.25)
    }

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width * root.level
      height: 4
      radius: 2
      color: root.ink
    }

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      x: parent.width * root.level - width / 2
      width: 12
      height: 12
      radius: 6
      color: root.ink
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onPressed: (mouse) => { root.dragging = true; root.dragValue = root.clamp(mouse.x / width); root.volumeRequested(root.dragValue) }
      onPositionChanged: (mouse) => {
        if (!root.dragging) return
        root.dragValue = root.clamp(mouse.x / width)
        root.volumeRequested(root.dragValue)
      }
      onReleased: root.dragging = false
      onCanceled: root.dragging = false
      onWheel: (wheel) => root.volumeRequested(root.clamp(root.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
    }
  }
}
