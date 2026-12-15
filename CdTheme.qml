import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Ui

// CD theme: a compact disc whose printed face is the album art. A silver
// rim, a clear plastic hub with the spindle hole and a faint rainbow sheen sell
// the look. It stays still (no spinning).
Item {
  id: root
  property string title: ""
  property string artist: ""
  property string album: ""
  property string artUrl: ""
  property bool playing: false
  property string textAlign: "center"
  property bool showProgress: true
  property real volume: 1
  property bool volumeSupported: false
  property string fontFamily: ""
  property int fontSize: 0
  property real position: 0
  property real length: 0
  property bool canSeek: false
  property bool canNext: false
  property bool canPrev: false
  property int discSize: 200
  // 0 = no shadow, 1 = the theme's own shadow; scales its opacity.
  property real shadowStrength: 1
  property string accentColor: "#d9482b"

  signal playPauseRequested()
  signal nextRequested()
  signal previousRequested()
  signal settingsRequested()
  signal volumeRequested(real value)
  signal openPlayerRequested()
  signal seekRequested(real seconds)

  readonly property bool hasArt: root.artUrl !== ""
  // Text color (TrackInfo.qml); Coverchy.qml binds it to Commons.Color.foreground.
  property color inkColor: "#f5ead6"
  readonly property color silverColor: "#c9ccd2"
  readonly property color hubColor: "#e9ebef"
  readonly property color holeColor: "#0d0d10"

  // The visible content (disc + text + controls row). Coverchy.qml uses it
  // as the window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  // discSize is the record's diameter (scaled by 0.98).
  readonly property real recordSize: discSize * 0.98
  readonly property real stageWidth: discSize
  readonly property real stageHeight: recordSize

  implicitWidth: stageWidth + 48
  implicitHeight: content.implicitHeight + 24

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.RightButton
    onClicked: root.settingsRequested()
  }

  Column {
    id: content
    anchors.centerIn: parent
    spacing: 6

    Item {
      id: stage
      width: root.stageWidth
      height: root.stageHeight

    Item {
      id: disc
      width: root.recordSize
      height: root.recordSize
      x: (root.discSize - width) / 2
      y: 0
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.4 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 0
      }

      Rectangle {
        id: discMask
        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: true
      }

      // Silver base, visible when there is no art and through the sheen.
      Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#e4e6ea" }
          GradientStop { position: 0.5; color: root.silverColor }
          GradientStop { position: 1.0; color: "#aeb2b9" }
        }
      }

      // Printed face: the album art over the whole disc.
      SizedImage {
        id: faceArt
        anchors.fill: parent
        url: root.artUrl
        crop: true
        asynchronous: true
        visible: root.hasArt && status === Image.Ready
        layer.enabled: true
        layer.effect: MultiEffect {
          maskEnabled: true
          maskSource: discMask
          maskThresholdMin: 0.5
          maskSpreadAtMin: 0.02
        }
      }

      // Rainbow sheen of the data side bleeding through, masked to the disc.
      Rectangle {
        anchors.fill: parent
        rotation: -30
        opacity: 0.12
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.3; color: "#40e0ff" }
          GradientStop { position: 0.5; color: "#ff5ad8" }
          GradientStop { position: 0.7; color: "#ffe45a" }
          GradientStop { position: 1.0; color: "transparent" }
        }
        layer.enabled: true
        layer.effect: MultiEffect {
          maskEnabled: true
          maskSource: discMask
          maskThresholdMin: 0.5
          maskSpreadAtMin: 0.02
        }
      }

      // Outer rim.
      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Qt.alpha("#ffffff", 0.55)
      }

      // Clear plastic hub around the spindle hole.
      Rectangle {
        anchors.centerIn: parent
        width: parent.width * 0.3
        height: width
        radius: width / 2
        color: Qt.alpha(root.hubColor, 0.82)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.7)
      }
      Rectangle {
        anchors.centerIn: parent
        width: parent.width * 0.38
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha("#000000", 0.18)
      }
      Rectangle {
        anchors.centerIn: parent
        width: parent.width * 0.12
        height: width
        radius: width / 2
        color: Qt.alpha(root.holeColor, 0.9)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.5)
      }
    }

    Item {
      id: hoverLayer
      x: disc.x
      y: disc.y
      width: disc.width
      height: disc.height

      HoverHandler { id: sleeveHover }

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#000000"
        opacity: sleeveHover.hovered ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }

      Loader {
        anchors.centerIn: parent
        Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: sleeveHover })
      }

      Loader {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.12
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.5
        height: 28
        Component.onCompleted: setSource(Qt.resolvedUrl("VolumeControl.qml"), { theme: root, hover: sleeveHover })
      }
    }
    }

    Loader {
      Component.onCompleted: setSource(Qt.resolvedUrl("TrackInfo.qml"), { theme: root })
    }
  }
}
