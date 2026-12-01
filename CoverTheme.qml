import QtQuick
import QtQuick.Effects
import qs.Commons

// Carátula theme: just the square cover art, no record.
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
  // Classic pressing palette: solid matte-black vinyl, a large cream label,
  // and a light spindle dot — a plain black record, not a colored one.
  readonly property color discColor: "#120f0d"
  readonly property color inkColor: "#f5ead6"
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

    // Square sleeve on top of the record.
    Item {
      id: sleeve
      y: root.sleeveTop
      width: root.discSize
      height: root.discSize
      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.55
        shadowBlur: 0.8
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
        color: root.inkColor
        opacity: 0.4
        visible: !root.hasArt || artImage.status !== Image.Ready
      }

      Image {
        id: artImage
        anchors.fill: parent
        source: root.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: root.hasArt && status === Image.Ready
      }

      // Hover-revealed controls on top of the cover. HoverHandler (not a
      // MouseArea) so hovering stays true while the pointer is over the buttons.
      HoverHandler { id: sleeveHover }

      Rectangle {
        anchors.fill: parent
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
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 20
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
