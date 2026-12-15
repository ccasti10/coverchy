import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Tocadiscos theme: a record spinning on the platter of a wood turntable. The
// art is the record's round center label and the tonearm follows the track's
// progress, back to its rest while paused.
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

  // The visible content (turntable + text). Coverchy.qml uses it as the
  // window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  // discSize is the record's diameter. The plinth leaves room on the right
  // for the tonearm.
  readonly property real plinthWidth: discSize * 1.45
  readonly property real plinthHeight: discSize * 1.12
  readonly property real platterX: discSize * 0.56
  readonly property real platterY: plinthHeight / 2

  // TrackInfo spans the whole plinth.
  readonly property real trackInfoWidth: plinthWidth

  implicitWidth: plinthWidth + 48
  implicitHeight: content.implicitHeight + 24

  // One full turn every 5 s, like the vinyl themes. Paused rather than
  // stopped, so play resumes from the current angle.
  property real spinAngle: 0
  NumberAnimation on spinAngle {
    from: 0
    to: 360
    duration: 5000
    loops: Animation.Infinite
    paused: !root.playing
  }

  // Tonearm angle, clockwise from pointing straight down: 0 at rest off the
  // record, 30 on the outer groove, 48 on the inner one (worked out for the
  // pivot, arm length and platter below). It follows the progress while
  // playing and goes back to rest in pause.
  readonly property real progress: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0
  readonly property real armAngle: root.playing ? 30 + 18 * root.progress : 0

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
      id: plinth
      width: root.plinthWidth
      height: root.plinthHeight
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.55 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 4
      }

      // Dark wood.
      Rectangle {
        anchors.fill: parent
        radius: root.discSize * 0.06
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.35)
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#5a3d2b" }
          GradientStop { position: 1.0; color: "#2e1f16" }
        }
      }

      // Platter with its metal rim.
      Rectangle {
        x: root.platterX - width / 2
        y: root.platterY - height / 2
        width: root.discSize * 1.05
        height: width
        radius: width / 2
        color: "#1d1d22"
        border.width: Math.max(2, root.discSize * 0.01)
        border.color: "#b8b8c0"
      }

      Item {
        id: disc
        x: root.platterX - width / 2
        y: root.platterY - height / 2
        width: root.discSize * 0.98
        height: width
        rotation: root.spinAngle

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: "#120f0d"
        }

        // Grooves.
        Repeater {
          model: 9
          Rectangle {
            required property int index
            anchors.centerIn: parent
            width: disc.width * (0.44 + index * 0.065)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0.96, 0.92, 0.84, 0.07)
          }
        }

        // Center label: the cover art cut to a circle, cream when there is none.
        Item {
          id: label
          anchors.centerIn: parent
          width: disc.width * 0.36
          height: width

          Rectangle {
            id: labelMask
            anchors.fill: parent
            radius: width / 2
            visible: false
            layer.enabled: true
          }

          Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#ece4d3"
          }

          SizedImage {
            id: artImage
            anchors.fill: parent
            url: root.artUrl
            crop: true
            asynchronous: true
            visible: false
          }

          MultiEffect {
            anchors.fill: parent
            source: artImage
            maskEnabled: true
            maskSource: labelMask
            visible: root.hasArt && artImage.status === Image.Ready
          }
        }

        // Spindle.
        Rectangle {
          anchors.centerIn: parent
          width: Math.max(4, root.discSize * 0.03)
          height: width
          radius: width / 2
          color: "#d9d9de"
        }
      }

      // Tonearm: an item at the pivot, rotated around it; the tube and the
      // headshell hang below it.
      Item {
        id: arm
        x: root.plinthWidth - root.discSize * 0.14
        y: root.discSize * 0.16
        width: 0
        height: 0
        transformOrigin: Item.TopLeft
        rotation: root.armAngle
        Behavior on rotation { NumberAnimation { duration: Style.duration(600); easing.type: Easing.InOutCubic } }

        Rectangle {
          x: -width / 2
          width: Math.max(3, root.discSize * 0.022)
          height: root.discSize * 0.85
          radius: width / 2
          color: "#c9c9d0"
        }

        Rectangle {
          x: -width / 2
          y: root.discSize * 0.85 - height / 2
          width: root.discSize * 0.07
          height: root.discSize * 0.1
          radius: 2
          color: "#2b2b30"
        }
      }

      // Pivot base.
      Rectangle {
        x: arm.x - width / 2
        y: arm.y - height / 2
        width: root.discSize * 0.13
        height: width
        radius: width / 2
        color: "#cfcfd6"

        Rectangle {
          anchors.centerIn: parent
          width: parent.width * 0.4
          height: width
          radius: width / 2
          color: "#45454c"
        }
      }

      // Power light in the Omarchy accent, dim while paused, and the knob.
      Rectangle {
        x: root.plinthWidth - root.discSize * 0.27
        y: root.plinthHeight - root.discSize * 0.115
        width: Math.max(5, root.discSize * 0.035)
        height: width
        radius: width / 2
        color: Commons.Color.accent
        opacity: root.playing ? 1 : 0.35
        Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
      }

      Rectangle {
        x: root.plinthWidth - root.discSize * 0.18
        y: root.plinthHeight - root.discSize * 0.14
        width: root.discSize * 0.08
        height: width
        radius: width / 2
        color: "#cfcfd6"
      }

      // Hover-revealed controls on the platter. HoverHandler (not a MouseArea)
      // so hovering stays true while the pointer is over the buttons.
      HoverHandler { id: sleeveHover }

      Item {
        x: root.platterX - root.discSize / 2
        y: root.platterY - root.discSize / 2
        width: root.discSize
        height: root.discSize

        Loader {
          anchors.centerIn: parent
          Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: sleeveHover })
        }

        Loader {
          anchors.bottom: parent.bottom
          anchors.bottomMargin: root.discSize * 0.12
          anchors.horizontalCenter: parent.horizontalCenter
          width: root.discSize * 0.6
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
