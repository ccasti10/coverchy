import QtQuick
import qs.Commons
import qs.Commons as Commons

// Title, artist and seekable progress bar under the art. Shared by every
// theme: loaded with setSource(url, { theme: root }) and reads the theme
// contract (title, artist, position, length, canSeek, showProgress, textAlign,
// fontFamily, fontSize, discSize, inkColor) straight from `theme`, calling its
// openPlayerRequested() / seekRequested() signals.
Column {
  id: root
  property Item theme: null
  // Width and text color: a theme may define trackInfoWidth / trackInfoInk
  // (Tocadiscos is wider than its record, Cristal writes white on its card).
  // Read live from the theme: an initial property passed to setSource would
  // be frozen at the theme's defaults (discSize 200) before Coverchy.qml
  // binds the real size.
  readonly property real infoWidth: root.theme.trackInfoWidth !== undefined ? root.theme.trackInfoWidth : root.theme.discSize
  readonly property color ink: root.theme.trackInfoInk !== undefined ? root.theme.trackInfoInk : root.theme.inkColor

  readonly property int hAlign: root.theme.textAlign === "left" ? Text.AlignLeft : root.theme.textAlign === "right" ? Text.AlignRight : Text.AlignHCenter
  readonly property string textFamily: root.theme.fontFamily !== "" ? root.theme.fontFamily : Style.font.family
  readonly property int bodySize: root.theme.fontSize > 0 ? root.theme.fontSize : Style.font.body
  readonly property int captionSize: root.theme.fontSize > 0 ? Math.max(8, Math.round(root.theme.fontSize * 0.83)) : Style.font.caption

  function formatTime(secs) {
    var s = Math.max(0, Math.floor(secs || 0))
    var m = Math.floor(s / 60)
    var r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  spacing: 6

  Column {
    width: root.infoWidth
    spacing: 1

    Text {
      textFormat: Text.PlainText
      width: parent.width
      horizontalAlignment: root.hAlign
      text: root.theme.title !== "" ? root.theme.title : "Sin reproducción"
      font.underline: titleArea.containsMouse
      MouseArea {
        id: titleArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.theme.openPlayerRequested()
      }
      color: root.ink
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
      text: root.theme.artist
      color: root.ink
      opacity: 0.75
      font.family: root.textFamily
      font.pixelSize: root.captionSize
      elide: Text.ElideRight
      maximumLineCount: 1
      visible: root.theme.artist !== ""
    }
  }

  Item {
    id: progress
    width: root.infoWidth
    height: 16
    visible: root.theme.showProgress && root.theme.length > 0
    readonly property real fraction: root.theme.length > 0 ? Math.min(1, Math.max(0, root.theme.position / root.theme.length)) : 0
    property bool dragging: false
    property real dragFraction: 0
    readonly property real shown: dragging ? dragFraction : fraction

    Text {
      textFormat: Text.PlainText
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: root.formatTime(progress.shown * root.theme.length)
      color: root.ink
      opacity: 0.7
      font.family: root.textFamily
      font.pixelSize: root.captionSize - 2
    }

    Text {
      textFormat: Text.PlainText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: root.formatTime(root.theme.length)
      color: root.ink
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

      // 4 px track, filled with the Omarchy accent; the knob shows on hover
      // or while dragging.
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Qt.alpha(root.ink, 0.22)
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * progress.shown
        height: 4
        radius: 2
        color: Commons.Color.accent
      }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width * progress.shown - width / 2
        width: 12
        height: 12
        radius: 6
        color: root.ink
        visible: root.theme.canSeek && (barArea.containsMouse || progress.dragging)
      }

      MouseArea {
        id: barArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.theme.canSeek
        cursorShape: root.theme.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
        function fractionAt(x) { return Math.min(1, Math.max(0, x / width)) }
        onPressed: (mouse) => { progress.dragging = true; progress.dragFraction = fractionAt(mouse.x) }
        onPositionChanged: (mouse) => { if (progress.dragging) progress.dragFraction = fractionAt(mouse.x) }
        onReleased: {
          progress.dragging = false
          root.theme.seekRequested(progress.dragFraction * root.theme.length)
        }
        onCanceled: progress.dragging = false
      }
    }
  }
}
