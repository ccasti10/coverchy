import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Polaroid theme: the art as an instant photo, slightly tilted, taped at the
// top, with the title and artist written in its white margin. A new track
// "develops" from grey to color.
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
  // Text color for the shared parts; Coverchy.qml binds it to
  // Commons.Color.foreground. The writing in the margin uses its own dark ink.
  property color inkColor: "#f5ead6"
  readonly property color paperColor: "#f4f1ea"
  readonly property color penColor: "#2a2a33"

  // The visible content (the photo). Coverchy.qml uses it as the window's
  // input mask, so the transparent padding around it is click-through.
  readonly property Item inputItem: content

  // discSize is the side of the picture; the frame adds a thin margin on
  // three sides and a wide one at the bottom for the writing.
  readonly property real margin: Math.max(8, discSize * 0.07)
  // Enough for the writing even on small sizes.
  readonly property real bandHeight: Math.max(discSize * 0.3, bodySize * 4)
  readonly property real frameWidth: discSize + margin * 2
  readonly property real frameHeight: discSize + margin + bandHeight
  readonly property int bodySize: root.fontSize > 0 ? root.fontSize : Style.font.body
  readonly property string penFamily: root.fontFamily !== "" ? root.fontFamily : "Liberation Serif"
  readonly property real progress: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0
  readonly property int hAlign: root.textAlign === "left" ? Text.AlignLeft : root.textAlign === "right" ? Text.AlignRight : Text.AlignHCenter

  // Room for the tilt and the tape.
  implicitWidth: frameWidth * 1.12 + 48
  implicitHeight: frameHeight * 1.1 + 24

  // 0 = grey, 1 = full color. Restarted whenever a new picture is ready.
  property real develop: 1
  NumberAnimation {
    id: developAnim
    target: root
    property: "develop"
    from: 0
    to: 1
    duration: 1000
    easing.type: Easing.OutCubic
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.RightButton
    onClicked: root.settingsRequested()
  }

  Item {
    id: content
    anchors.centerIn: parent
    width: root.frameWidth
    height: root.frameHeight
    rotation: -4

    Item {
      id: photo
      anchors.fill: parent
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.5 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 5
      }

      Rectangle {
        anchors.fill: parent
        radius: 3
        color: root.paperColor
      }

      Item {
        id: picture
        x: root.margin
        y: root.margin
        width: root.discSize
        height: root.discSize

        Rectangle {
          anchors.fill: parent
          color: "#1a1613"
        }

        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          text: "󰝚"
          font.pixelSize: picture.width * 0.4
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
          onStatusChanged: if (status === Image.Ready) developAnim.restart()
          layer.enabled: root.develop < 1
          layer.effect: MultiEffect {
            saturation: root.develop - 1
            brightness: (1 - root.develop) * 0.15
          }
        }

        // Hover-revealed controls at the bottom of the picture, over a
        // gradient, as on the square-cover themes.
        HoverHandler { id: sleeveHover }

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

      // The writing in the margin: title (click: bring the player forward),
      // artist and times, and a thin progress line.
      Column {
        x: root.margin
        y: root.margin + root.discSize + root.bandHeight * 0.12
        width: root.discSize
        spacing: 2

        Text {
          width: parent.width
          textFormat: Text.PlainText
          elide: Text.ElideRight
          horizontalAlignment: root.hAlign
          text: root.title !== "" ? root.title : "Sin reproducción"
          color: root.penColor
          font.family: root.penFamily
          font.italic: true
          font.pixelSize: Math.round(root.bodySize * 1.25)

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openPlayerRequested()
          }
        }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          elide: Text.ElideRight
          horizontalAlignment: root.hAlign
          visible: root.artist !== ""
          text: root.artist
          color: root.penColor
          opacity: 0.7
          font.family: root.penFamily
          font.italic: true
          font.pixelSize: root.bodySize
        }

        Item {
          width: parent.width
          height: 8
          visible: root.showProgress && root.length > 0

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 2
            radius: 1
            color: Qt.alpha(root.penColor, 0.15)
          }

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * root.progress
            height: 2
            radius: 1
            color: Commons.Color.accent
          }
        }
      }
    }

    // A strip of translucent tape holding the photo.
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: -height / 2
      width: root.frameWidth * 0.3
      height: Math.max(12, root.discSize * 0.09)
      rotation: 3
      color: "#e8dcb0"
      opacity: 0.75
    }
  }
}
