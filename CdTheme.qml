import QtQuick
import QtQuick.Effects
import qs.Commons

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
  readonly property string textFamily: fontFamily !== "" ? fontFamily : Style.font.family
  readonly property int bodySize: fontSize > 0 ? fontSize : Style.font.body
  readonly property int captionSize: fontSize > 0 ? Math.max(8, Math.round(fontSize * 0.83)) : Style.font.caption
  property real position: 0
  property real length: 0
  property bool canSeek: false
  property bool canNext: false
  property bool canPrev: false
  property int discSize: 200
  property string accentColor: "#d9482b"

  signal playPauseRequested()
  signal nextRequested()
  signal previousRequested()
  signal settingsRequested()
  signal volumeRequested(real value)
  signal openPlayerRequested()
  signal seekRequested(real seconds)

  readonly property int hAlign: textAlign === "left" ? Text.AlignLeft : textAlign === "right" ? Text.AlignRight : Text.AlignHCenter
  readonly property bool hasArt: root.artUrl !== ""
  readonly property color inkColor: "#f5ead6"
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

  function formatTime(secs) {
    var t = Math.max(0, Math.floor(secs || 0))
    var m = Math.floor(t / 60)
    var r = t % 60
    return m + ":" + (r < 10 ? "0" : "") + r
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
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.4
        shadowBlur: 0.8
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
      Image {
        id: faceArt
        anchors.fill: parent
        source: root.artUrl
        fillMode: Image.PreserveAspectCrop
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
        id: controlsLoader
        anchors.centerIn: parent
        source: Qt.resolvedUrl("Controls.qml")
      }

      Loader {
        id: volumeLoader
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.12
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.5
        height: 28
        source: Qt.resolvedUrl("VolumeControl.qml")
      }
    }
    }

    Column {
      width: root.discSize
      spacing: 1

      Text {
        textFormat: Text.PlainText
        width: parent.width
        horizontalAlignment: root.hAlign
        text: root.title !== "" ? root.title : "Sin reproducción"
        font.underline: titleArea.containsMouse
        MouseArea {
          id: titleArea
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.openPlayerRequested()
        }
        color: root.inkColor
        font.bold: true
        font.family: root.textFamily
        font.pixelSize: root.bodySize
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        horizontalAlignment: root.hAlign
        text: root.artist
        color: root.inkColor
        opacity: 0.75
        font.family: root.textFamily
        font.pixelSize: root.captionSize
        elide: Text.ElideRight
        maximumLineCount: 1
        visible: root.artist !== ""
      }
    }

    Item {
      id: progress
      width: root.discSize
      height: 16
      visible: root.showProgress && root.length > 0
      readonly property real fraction: root.length > 0 ? Math.min(1, Math.max(0, root.position / root.length)) : 0
      property bool dragging: false
      property real dragFraction: 0
      readonly property real shown: dragging ? dragFraction : fraction

      Text {
        textFormat: Text.PlainText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.formatTime(progress.shown * root.length)
        color: root.inkColor
        opacity: 0.7
        font.family: root.textFamily
        font.pixelSize: root.captionSize - 2
      }

      Text {
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.formatTime(root.length)
        color: root.inkColor
        opacity: 0.7
        font.family: root.textFamily
        font.pixelSize: root.captionSize - 2
      }

      Item {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 28
        anchors.rightMargin: 28
        anchors.verticalCenter: parent.verticalCenter
        height: 14

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width
          height: 3
          radius: 1.5
          color: Qt.alpha(root.inkColor, 0.22)
        }

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width * progress.shown
          height: 3
          radius: 1.5
          color: root.inkColor
        }

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          x: parent.width * progress.shown - width / 2
          width: 8
          height: 8
          radius: 4
          color: root.inkColor
          visible: root.canSeek && (barArea.containsMouse || progress.dragging)
        }

        MouseArea {
          id: barArea
          anchors.fill: parent
          hoverEnabled: true
          enabled: root.canSeek
          cursorShape: root.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
          function fractionAt(x) { return Math.min(1, Math.max(0, x / width)) }
          onPressed: (mouse) => { progress.dragging = true; progress.dragFraction = fractionAt(mouse.x) }
          onPositionChanged: (mouse) => { if (progress.dragging) progress.dragFraction = fractionAt(mouse.x) }
          onReleased: {
            progress.dragging = false
            root.seekRequested(progress.dragFraction * root.length)
          }
          onCanceled: progress.dragging = false
        }
      }
    }

  }

  Binding { target: controlsLoader.item; property: "shown"; value: sleeveHover.hovered; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "playing"; value: root.playing; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "canNext"; value: root.canNext; when: controlsLoader.status === Loader.Ready }
  Binding { target: controlsLoader.item; property: "canPrev"; value: root.canPrev; when: controlsLoader.status === Loader.Ready }

  Connections {
    target: controlsLoader.item
    function onPlayPauseRequested() { root.playPauseRequested() }
    function onNextRequested() { root.nextRequested() }
    function onPreviousRequested() { root.previousRequested() }
  }

  Binding { target: volumeLoader.item; property: "shown"; value: sleeveHover.hovered; when: volumeLoader.status === Loader.Ready }
  Binding { target: volumeLoader.item; property: "volume"; value: root.volume; when: volumeLoader.status === Loader.Ready }
  Binding { target: volumeLoader.item; property: "supported"; value: root.volumeSupported; when: volumeLoader.status === Loader.Ready }

  Connections {
    target: volumeLoader.item
    function onVolumeRequested(value) { root.volumeRequested(value) }
  }
}
