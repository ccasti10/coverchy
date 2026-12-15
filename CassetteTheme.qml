import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Commons
import qs.Ui

// Cassette theme: a classic compact cassette. The album art fills the top band
// of the paper label; the tape window sits inside the label, as on a real
// tape. The tape pack on each reel follows the song's progress (the left reel
// empties while the right one fills), and the reels turn while playing (the
// same pausable spin as the disc themes). The label stripe takes `accentColor` (the Omarchy accent).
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
  readonly property string textFamily: fontFamily !== "" ? fontFamily : Style.font.family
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
  readonly property color shellColor: "#2b2931"
  readonly property color shellEdgeColor: "#4c4955"
  readonly property color paperColor: "#eee5d0"
  readonly property color paperInkColor: "#2a2520"
  readonly property color windowColor: "#121114"
  readonly property color tapeColor: "#4a3326"
  readonly property color reelColor: "#e9e4d8"
  readonly property real bodyRadius: Math.max(6, discSize * 0.04)
  readonly property real progressFraction: length > 0 ? Math.min(1, Math.max(0, position / length)) : 0

  // The visible content (disc + text + controls row). Coverchy.qml uses it
  // as the window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  // discSize is the cassette's width.
  readonly property real stageWidth: discSize
  readonly property real stageHeight: discSize * 0.66

  implicitWidth: stageWidth + 48
  implicitHeight: content.implicitHeight + 24

  // One full turn every 5 s (calmer than a real 33 RPM record). Paused
  // rather than stopped, so play resumes from the current angle.
  property real spinAngle: 0
  NumberAnimation on spinAngle {
    from: 0
    to: 360
    duration: 5000
    loops: Animation.Infinite
    paused: !root.playing
  }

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
      id: body
      anchors.fill: parent

      // Smoked plastic shell with a soft halo.
      Rectangle {
        id: shell
        anchors.fill: parent
        radius: root.bodyRadius
        border.width: 1
        border.color: root.shellEdgeColor
        gradient: Gradient {
          GradientStop { position: 0.0; color: Qt.lighter(root.shellColor, 1.18) }
          GradientStop { position: 1.0; color: Qt.darker(root.shellColor, 1.15) }
        }
        layer.enabled: true
        layer.effect: MultiEffect {
          shadowEnabled: root.shadowStrength > 0
          shadowColor: "#000000"
          shadowOpacity: Math.min(1, 0.45 * root.shadowStrength)
          shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
          shadowHorizontalOffset: 0
          shadowVerticalOffset: 0
        }
      }

      // Screws: four corners plus the one at the top center.
      Repeater {
        model: [[0.045, 0.06], [0.955, 0.06], [0.5, 0.04], [0.045, 0.94], [0.955, 0.94]]
        delegate: Rectangle {
          required property var modelData
          width: Math.max(4, body.width * 0.026)
          height: width
          radius: width / 2
          x: body.width * modelData[0] - width / 2
          y: body.height * modelData[1] - height / 2
          color: "#15141a"
          border.width: 1
          border.color: Qt.alpha("#ffffff", 0.2)
        }
      }

      // Paper label.
      Rectangle {
        id: paper
        x: body.width * 0.06
        y: body.height * 0.075
        width: body.width * 0.88
        height: body.height * 0.68
        radius: 4
        color: root.paperColor

        // The art fills the whole label; the tape window sits on top of it.
        Rectangle {
          id: artBand
          x: 3
          y: 3
          width: parent.width - 6
          height: parent.height - 6
          radius: 2
          color: Qt.darker(root.paperColor, 1.2)
          clip: true

          SizedImage {
            anchors.fill: parent
            url: root.artUrl
            crop: true
            verticalAlignment: Image.AlignTop
            asynchronous: true
            visible: root.hasArt && status === Image.Ready
          }
        }

        // Colored stripe along the bottom of the label (the configurable accent).
        Rectangle {
          id: stripe
          x: 3
          y: parent.height - 3 - height
          width: parent.width - 6
          height: Math.max(3, parent.height * 0.08)
          color: root.accentColor
        }

        // Side marker: a small paper tab at the left of the window.
        Rectangle {
          x: parent.width * 0.05
          y: tapeWindow.y + (tapeWindow.height - height) / 2
          width: Math.max(14, body.width * 0.1)
          height: width
          radius: 3
          color: root.paperColor
          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "A"
            color: root.paperInkColor
            font.family: root.textFamily
            font.bold: true
            font.pixelSize: Math.max(10, parent.width * 0.7)
          }
        }

        // Tape window, inside the label.
        Rectangle {
          id: tapeWindow
          x: (parent.width - width) / 2
          y: parent.height * 0.5
          width: parent.width * 0.62
          height: parent.height * 0.34
          radius: height / 2
          color: root.windowColor
          border.width: 1
          border.color: Qt.alpha("#000000", 0.5)

          // Tape strung along the bottom of the window, between the packs.
          Rectangle {
            x: tapeWindow.width * 0.24
            width: tapeWindow.width * 0.52
            y: tapeWindow.height * 0.9
            height: Math.max(1, tapeWindow.height * 0.03)
            color: root.tapeColor
          }

          Repeater {
            model: [0.24, 0.76]
            delegate: Item {
              required property real modelData
              required property int index
              readonly property real maxPack: tapeWindow.height * 0.94
              readonly property real hubD: tapeWindow.height * 0.36
              readonly property real minPack: hubD * 1.3
              // Left reel starts full and empties; the right one the opposite.
              readonly property real fill: index === 0 ? 1 - root.progressFraction : root.progressFraction
              readonly property real packD: minPack + (maxPack - minPack) * fill
              width: maxPack
              height: maxPack
              x: tapeWindow.width * modelData - width / 2
              y: (tapeWindow.height - height) / 2

              Rectangle {
                anchors.centerIn: parent
                width: parent.packD
                height: width
                radius: width / 2
                color: root.tapeColor
                border.width: 1
                border.color: Qt.alpha("#ffffff", 0.07)
                Behavior on width { NumberAnimation { duration: Style.duration(450); easing.type: Easing.OutCubic } }
              }

              // The hub: a ring with six inward teeth, turning while playing.
              Item {
                anchors.centerIn: parent
                width: parent.hubD
                height: width
                rotation: root.spinAngle

                Rectangle {
                  anchors.fill: parent
                  radius: width / 2
                  color: root.reelColor
                }
                Rectangle {
                  anchors.centerIn: parent
                  width: parent.width * 0.66
                  height: width
                  radius: width / 2
                  color: root.windowColor
                }
                Repeater {
                  model: 6
                  delegate: Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index * 60
                    Rectangle {
                      anchors.horizontalCenter: parent.horizontalCenter
                      y: parent.height * 0.14
                      width: Math.max(1.5, parent.width * 0.1)
                      height: parent.height * 0.14
                      color: root.reelColor
                    }
                  }
                }
              }
            }
          }

          // Faint glare across the window.
          Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
              GradientStop { position: 0.0; color: Qt.alpha("#ffffff", 0.1) }
              GradientStop { position: 0.45; color: "transparent" }
            }
          }
        }
      }

      // Base plate: a trapezoid with the head openings and two holes.
      Shape {
        id: basePlate
        x: body.width * 0.17
        y: body.height * 0.76
        width: body.width * 0.66
        height: body.height * 0.24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          fillColor: "#201e26"
          strokeColor: Qt.alpha("#ffffff", 0.1)
          strokeWidth: 1
          startX: 0
          startY: 0
          PathLine { x: basePlate.width; y: 0 }
          PathLine { x: basePlate.width * 0.9; y: basePlate.height }
          PathLine { x: basePlate.width * 0.1; y: basePlate.height }
          PathLine { x: 0; y: 0 }
        }
        Repeater {
          model: [[0.17, 0.5, 1], [0.83, 0.5, 1], [0.38, 0.55, 0], [0.5, 0.55, 0], [0.62, 0.55, 0]]
          delegate: Rectangle {
            required property var modelData
            width: modelData[2] === 1 ? Math.max(4, body.width * 0.03) : Math.max(3, body.width * 0.04)
            height: modelData[2] === 1 ? width : basePlate.height * 0.38
            radius: modelData[2] === 1 ? width / 2 : 1
            x: basePlate.width * modelData[0] - width / 2
            y: basePlate.height * modelData[1] - height / 2
            color: "#0b0a0d"
          }
        }
      }
    }

    Item {
      id: hoverLayer
      x: body.x
      y: body.y
      width: body.width
      height: body.height

      HoverHandler { id: sleeveHover }

      Rectangle {
        anchors.fill: parent
        radius: root.bodyRadius
        color: "#000000"
        opacity: sleeveHover.hovered ? 0.5 : 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }

      Loader {
        anchors.centerIn: parent
        Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: sleeveHover })
      }

      Loader {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.06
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
