import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Ui

// Vinilo arriba theme: square sleeve with the record rising out of its top
// edge; the album art is also the record's center label.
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
  // Classic pressing palette: solid matte-black vinyl, a large cream label,
  // and a light spindle dot — a plain black record, not a colored one.
  readonly property color discColor: "#120f0d"
  // Text color (TrackInfo.qml); Coverchy.qml binds it to Color.foreground.
  property color inkColor: "#f5ead6"
  readonly property color labelColor: "#ece4d3"
  readonly property color labelInkColor: "#3a322b"
  readonly property color ringColor: "#3ee0a0"

  // Dense, tightly-spaced groove rings (real vinyl has dozens, not a handful) —
  // generated instead of listed so the spacing stays even if discSize changes.
  readonly property var grooveFractions: {
    var arr = []
    var steps = 26
    var outer = 0.97
    var inner = 0.46
    for (var i = 0; i < steps; i++)
      arr.push(outer - i * (outer - inner) / (steps - 1))
    return arr
  }

  // The visible content (disc + text + controls row). Coverchy.qml uses it
  // as the window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  // discSize is the side of the square sleeve; the record is almost as big as
  // the sleeve and peeks out of its right edge (~56% of the record visible).
  readonly property real recordSize: discSize * 0.98
  readonly property real stageWidth: discSize
  // The record's top sits 0.607 * discSize above the sleeve's top edge.
  readonly property real sleeveTop: discSize * 0.607
  readonly property real stageHeight: sleeveTop + discSize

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
      id: disc
      width: root.recordSize
      height: root.recordSize
      x: (root.discSize - width) / 2
      y: 0
      rotation: root.spinAngle
      // Soft halo so the disc reads as a solid object instead of blending
      // into whatever is behind the widget. No offset, so it stays even
      // while the disc spins.
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.45 * root.shadowStrength)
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

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.discColor
      }

      Repeater {
        model: root.grooveFractions
        delegate: Rectangle {
          required property real modelData
          required property int index
          anchors.centerIn: disc
          width: disc.width * modelData
          height: width
          radius: width / 2
          color: "transparent"
          border.width: 1
          border.color: Qt.alpha("#f5ead6", index % 3 === 0 ? 0.16 : 0.07)
        }
      }

      // Diagonal glossy highlight, masked to the disc's circle.
      Rectangle {
        anchors.fill: parent
        rotation: 35
        opacity: 0.14
        gradient: Gradient {
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.42; color: Qt.alpha("#f5ead6", 0.55) }
          GradientStop { position: 0.58; color: "transparent" }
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

      Item {
        id: label
        anchors.centerIn: disc
        width: disc.width * 0.46
        height: width

        Rectangle {
          id: labelMask
          anchors.fill: parent
          radius: width / 2
          visible: false
          // Needs its own texture, otherwise MultiEffect masks everything out.
          layer.enabled: true
        }

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: root.labelColor
          visible: !root.hasArt || labelArt.status !== Image.Ready
        }

        SizedImage {
          id: labelArt
          anchors.fill: parent
          url: root.artUrl
          crop: true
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

        // Slight darkening so the ring and spindle read on any artwork.
        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: "#000000"
          opacity: 0.25
        }

        // Accent ring + spindle, like the reference.
        Rectangle {
          anchors.centerIn: parent
          width: label.width * 0.5
          height: width
          radius: width / 2
          color: "#101010"
          border.width: Math.max(2, label.width * 0.03)
          border.color: root.ringColor
        }

        Rectangle {
          anchors.centerIn: parent
          width: label.width * 0.09
          height: width
          radius: width / 2
          color: root.ringColor
        }
      }
    }

    // Square sleeve on top of the record.
    Item {
      id: sleeve
      y: root.sleeveTop
      width: root.discSize
      height: root.discSize
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.5 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: -3
      }

      Rectangle {
        anchors.fill: parent
        color: "#1a1613"
      }

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰝚"
        font.pixelSize: sleeve.width * 0.4
        color: "#f5ead6"
        opacity: 0.4
        visible: !root.hasArt || artImage.status !== Image.Ready
      }

      SizedImage {
        id: artImage
        anchors.fill: parent
        url: root.artUrl
        crop: true
        asynchronous: true
        visible: root.hasArt && status === Image.Ready
      }

      // Hover-revealed controls on top of the cover. HoverHandler (not a
      // MouseArea) so hovering stays true while the pointer is over the buttons.
      HoverHandler { id: sleeveHover }

      // Dark toward the bottom, where the controls sit, so the art stays
      // visible above them.
      Rectangle {
        anchors.fill: parent
        opacity: sleeveHover.hovered ? 1 : 0
        gradient: Gradient {
          GradientStop { position: 0.35; color: "#00000000" }
          GradientStop { position: 1.0; color: "#b3000000" }
        }
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }

      Loader {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34
        Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: sleeveHover })
      }

      Loader {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 20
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
