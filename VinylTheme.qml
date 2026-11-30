import QtQuick
import QtQuick.Effects
import qs.Commons

// Vinilo theme: cover art as the center label of a spinning record.
// Rotation is a plain per-frame accumulator (same idiom as Musica's own
// wave-motion timer), not a QML Animation — that way pausing and resuming
// continue from the current angle instead of snapping back to 0.
Item {
  id: root
  property string title: ""
  property string artist: ""
  property string album: ""
  property string artUrl: ""
  property bool playing: false
  property bool canNext: false
  property bool canPrev: false
  property int discSize: 200

  signal playPauseRequested()
  signal nextRequested()
  signal previousRequested()

  readonly property bool hasArt: root.artUrl !== ""
  readonly property color discColor: "#1c1510"
  readonly property color inkColor: "#f5ead6"

  // The visible content (disc + text + controls row). Coverchy.qml uses it
  // as the window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  implicitWidth: discSize + 48
  implicitHeight: discSize + 96

  property real spinAngle: 0
  Timer {
    interval: 16
    running: root.playing
    repeat: true
    // One full turn every 1800ms (33 RPM record).
    onTriggered: root.spinAngle = (root.spinAngle + 16 * 360 / 1800) % 360
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
  }

  Column {
    id: content
    anchors.centerIn: parent
    spacing: 10

    Item {
      id: disc
      width: root.discSize
      height: root.discSize
      anchors.horizontalCenter: parent.horizontalCenter
      rotation: root.spinAngle

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.discColor
      }

      Repeater {
        model: [0.90, 0.78, 0.66, 0.56, 0.47]
        delegate: Rectangle {
          required property real modelData
          anchors.centerIn: disc
          width: disc.width * modelData
          height: width
          radius: width / 2
          color: "transparent"
          border.width: 1
          border.color: Qt.alpha(root.inkColor, 0.08)
        }
      }

      Item {
        id: label
        anchors.centerIn: disc
        width: disc.width * 0.38
        height: width

        Rectangle {
          id: labelMask
          anchors.fill: parent
          radius: width / 2
          visible: false
          // MultiEffect samples maskSource as a texture; without its own
          // layer the hidden Rectangle provides no texture and the art is
          // masked out entirely.
          layer.enabled: true
        }

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: Qt.darker(root.discColor, 1.3)
          visible: !root.hasArt || artImage.status !== Image.Ready
        }

        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          text: "󰝚"
          font.pixelSize: label.width * 0.4
          color: root.inkColor
          opacity: 0.6
          visible: !root.hasArt || artImage.status !== Image.Ready
        }

        Image {
          id: artImage
          anchors.fill: parent
          source: root.artUrl
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          visible: root.hasArt && status === Image.Ready
          layer.enabled: true
          layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: labelMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.02
          }
        }

        Rectangle {
          anchors.centerIn: parent
          width: 6
          height: 6
          radius: 3
          color: root.discColor
        }
      }
    }

    Column {
      width: root.discSize
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 2

      Text {
        textFormat: Text.PlainText
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.title !== "" ? root.title : "Sin reproducción"
        color: root.inkColor
        font.bold: true
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.artist
        color: root.inkColor
        opacity: 0.75
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
        maximumLineCount: 1
        visible: root.artist !== ""
      }
    }

    Loader {
      id: controlsLoader
      anchors.horizontalCenter: parent.horizontalCenter
      source: Qt.resolvedUrl("Controls.qml")
    }
  }

  Binding { target: controlsLoader.item; property: "shown"; value: hoverArea.containsMouse; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "playing"; value: root.playing; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "canNext"; value: root.canNext; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "canPrev"; value: root.canPrev; when: controlsLoader.status === Loader.Ready }

  Connections {
    target: controlsLoader.item
    function onPlayPauseRequested() { root.playPauseRequested() }
    function onNextRequested() { root.nextRequested() }
    function onPreviousRequested() { root.previousRequested() }
  }
}
