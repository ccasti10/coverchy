import QtQuick
import qs.Commons
import qs.Commons as Commons

// Hover-revealed prev / play-pause / next row. Loaded by a theme with
// setSource(url, { theme: root, hover: <its HoverHandler> }); reads the
// theme's playing/canNext/canPrev and calls its Requested() signals.
// Round buttons as in mockup A: previous / next are bare glyphs that get a
// translucent circle ringed in the accent on hover; play / pause is a larger
// circle filled with the theme's accent.
Item {
  id: root
  property Item theme: null
  property HoverHandler hover: null
  // Cristal shows them all the time (no hover handler needed then).
  property bool alwaysShown: false
  readonly property bool shown: root.alwaysShown || (root.hover !== null && root.hover.hovered)
  readonly property bool playing: root.theme.playing
  readonly property bool canNext: root.theme.canNext
  readonly property bool canPrev: root.theme.canPrev
  function playPauseRequested() { root.theme.playPauseRequested() }
  function nextRequested() { root.theme.nextRequested() }
  function previousRequested() { root.theme.previousRequested() }

  // Light glyphs on the theme's dark hover scrim, whatever the palette.
  readonly property color ink: "#f5ead6"

  implicitWidth: row.implicitWidth
  implicitHeight: 56
  opacity: shown ? 1 : 0
  // Shrink the row on small artwork (64 px minimum) so it stays inside it.
  scale: (shown ? 1 : 0.97) * Math.min(1, root.theme.discSize / (row.implicitWidth + 24))
  visible: opacity > 0.01

  Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
  Behavior on scale {
    NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 12

    RoundButton {
      anchors.verticalCenter: parent.verticalCenter
      size: 40
      glyph: "󰒮"
      glyphSize: 20
      enabled: root.canPrev
      onClicked: root.previousRequested()
    }

    RoundButton {
      anchors.verticalCenter: parent.verticalCenter
      size: 52
      glyph: root.playing ? "󰏤" : "󰐊"
      glyphSize: 26
      filled: true
      onClicked: root.playPauseRequested()
    }

    RoundButton {
      anchors.verticalCenter: parent.verticalCenter
      size: 40
      glyph: "󰒭"
      glyphSize: 20
      enabled: root.canNext
      onClicked: root.nextRequested()
    }
  }

  // A round button: on hover a translucent light circle ringed in the
  // accent, or (filled) the accent circle with the glyph in the theme
  // background, a little larger on hover. Disabled buttons fade and take no
  // clicks.
  component RoundButton: Item {
    id: button
    property int size: 36
    property string glyph: ""
    property int glyphSize: 18
    property bool filled: false
    signal clicked()
    width: size
    height: size
    opacity: enabled ? 1 : 0.35

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: button.filled ? Commons.Color.accent : Qt.alpha(root.ink, area.containsMouse ? 0.16 : 0)
      border.width: !button.filled && area.containsMouse ? 2 : 0
      border.color: Commons.Color.accent
      scale: area.containsMouse ? 1.06 : 1
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }

    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: button.glyph
      font.pixelSize: button.glyphSize
      color: button.filled ? Commons.Color.background : root.ink
    }

    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      enabled: button.enabled
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }
}
