import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Ui

// Carátula theme: just the square cover art, no record.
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

  // The visible content (cover + text). Coverchy.qml uses it
  // as the window's input mask, so the transparent padding around it is
  // click-through.
  readonly property Item inputItem: content

  // discSize is the side of the square sleeve; the record is almost as big as
  // the sleeve and peeks out of its right edge (~56% of the record visible).
  readonly property real recordSize: discSize * 0.98
  readonly property real stageWidth: discSize
    readonly property real sleeveTop: 0
  readonly property real stageHeight: discSize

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
        shadowOpacity: Math.min(1, 0.55 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 4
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
