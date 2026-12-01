import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Commons

// Cassette theme: a classic compact cassette. The album art fills the top band
// of the paper label; the tape window sits inside the label, as on a real
// tape. The tape pack on each reel follows the song's progress (the left reel
// empties while the right one fills), and the reels turn while playing, using
// the same per-frame accumulator as the disc themes so pausing keeps the
// angle. The label stripe takes `accentColor`.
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

  function formatTime(secs) {
    var t = Math.max(0, Math.floor(secs || 0))
    var m = Math.floor(t / 60)
    var r = t % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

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
          shadowEnabled: true
          shadowColor: "#000000"
          shadowOpacity: 0.45
          shadowBlur: 0.8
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

          Image {
            anchors.fill: parent
            source: root.artUrl
            fillMode: Image.PreserveAspectCrop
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
        id: controlsLoader
        anchors.centerIn: parent
        source: Qt.resolvedUrl("Controls.qml")
      }

      Loader {
        id: volumeLoader
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.06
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
