import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Ui

// Cristal theme: a horizontal card. Its background is the same art scaled up
// and blurred, so the card takes each record's colors; the sharp art sits on
// the left, the text and the controls (always shown) on the right.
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
  // Bound by Coverchy.qml to Commons.Color.foreground; the card's own text is white
  // instead, on the darkened blur, whatever the palette.
  property color inkColor: "#f5ead6"

  // The visible content (the card). Coverchy.qml uses it as the window's
  // input mask, so the transparent padding around it is click-through.
  readonly property Item inputItem: content

  // The art and the text column both follow the size setting, so the card
  // keeps its proportions from S to XL.
  readonly property real artSide: Math.max(64, discSize * 0.8)
  readonly property real pad: 22
  readonly property real textWidth: Math.max(200, Math.round(discSize * 1.5))
  // TrackInfo (read live): as wide as the text column, white on the blur.
  readonly property real trackInfoWidth: textWidth
  readonly property color trackInfoInk: "#ffffff"
  readonly property real cardWidth: artSide + pad * 3 + textWidth
  readonly property real cardHeight: artSide + pad * 2

  implicitWidth: cardWidth + 48
  implicitHeight: cardHeight + 24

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
    width: root.cardWidth
    height: root.cardHeight

    // Shadow under the card.
    Rectangle {
      anchors.fill: parent
      radius: 18
      color: "#1a1613"
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: root.shadowStrength > 0
        shadowColor: "#000000"
        shadowOpacity: Math.min(1, 0.55 * root.shadowStrength)
        shadowBlur: root.shadowStrength > 1 ? 1 : 0.8
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 4
      }
    }

    Rectangle {
      id: cardMask
      anchors.fill: parent
      radius: 18
      visible: false
      layer.enabled: true
    }

    // Decoded tiny on purpose: it is blurred and stretched over the card.
    SizedImage {
      id: blurSource
      width: 48
      height: 48
      url: root.artUrl
      crop: true
      asynchronous: true
      visible: false
    }

    MultiEffect {
      anchors.fill: parent
      source: blurSource
      visible: root.hasArt && blurSource.status === Image.Ready
      blurEnabled: true
      blur: 1
      blurMax: 32
      // No padding around the blur: the mask is the card, so anything drawn
      // past it showed as a pale rectangle around the rounded corners.
      autoPaddingEnabled: false
      saturation: 0.15
      maskEnabled: true
      maskSource: cardMask
    }

    Rectangle {
      anchors.fill: parent
      radius: 18
      color: "#000000"
      opacity: 0.35
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.22)
    }

    Item {
      id: cover
      x: root.pad
      y: root.pad
      width: root.artSide
      height: root.artSide

      Rectangle {
        id: coverMask
        anchors.fill: parent
        radius: 8
        visible: false
        layer.enabled: true
      }

      Rectangle {
        anchors.fill: parent
        radius: 8
        color: "#1a1613"
      }

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰝚"
        font.pixelSize: cover.width * 0.4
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
        visible: false
      }

      MultiEffect {
        anchors.fill: parent
        source: artImage
        maskEnabled: true
        maskSource: coverMask
        visible: root.hasArt && artImage.status === Image.Ready
      }
    }

    Column {
      x: root.pad * 2 + root.artSide
      anchors.verticalCenter: parent.verticalCenter
      width: root.textWidth
      spacing: 4

      Loader {
        Component.onCompleted: setSource(Qt.resolvedUrl("TrackInfo.qml"), { theme: root })
      }

      Loader {
        anchors.horizontalCenter: parent.horizontalCenter
        Component.onCompleted: setSource(Qt.resolvedUrl("Controls.qml"), { theme: root, hover: null, alwaysShown: true })
      }
    }
  }
}
