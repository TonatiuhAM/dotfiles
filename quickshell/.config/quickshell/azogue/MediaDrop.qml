import QtQuick

// What's playing: a small pill beside the main one (previous, pause, next and the title) while
// something plays. See SideDrop.qml for how it moves.
SideDrop {
  id: root

  property bool playing: false
  property bool hasPlayer: false
  property string title: ""
  property bool canPrev: true
  property bool canNext: true
  property bool seeks: false // the side buttons move 10 s instead of changing song
  signal prevRequested()
  signal toggleRequested()
  signal nextRequested()
  signal titleClicked()
  property bool held: false // its panel is out (MediaPanel.qml): stays until it comes back
  onHeldChanged: hold()

  property int lingerTime: 5000 // stays this long once paused, to be able to resume from it
  property real maxTitle: 150

  // `active` is set and cleared by hand: it has to outlive `playing` without a gap in between
  function hold() {
    if (playing) { lingerTimer.stop(); active = true }
    else if (active) lingerTimer.restart()
  }
  onPlayingChanged: hold()
  onHasPlayerChanged: hold()
  // paused with the cursor on it: some more time after it leaves
  onHoveredChanged: if (!hovered) hold()
  Component.onCompleted: hold()

  // keeps the last title while it's swallowed
  property string shownTitle: ""
  onTitleChanged: if (title !== "") shownTitle = title

  Timer {
    id: lingerTimer
    // the player itself is gone: nothing to resume, just long enough for a change of song
    interval: root.hasPlayer ? root.lingerTime : 700
    onTriggered: if (!root.held && (!hovered || !root.hasPlayer)) root.active = false
  }

  DropButton { icon: String.fromCodePoint(root.seeks ? 0xfaba : 0xed48); usable: root.canPrev || root.seeks; onClicked: root.prevRequested() }
  DropButton { icon: String.fromCodePoint(root.playing ? 0xed45 : 0xed46); onClicked: root.toggleRequested() }
  DropButton { icon: String.fromCodePoint(root.seeks ? 0xfac2 : 0xed49); usable: root.canNext || root.seeks; onClicked: root.nextRequested() }
  Item { width: 3; height: 1 }
  Text {
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.maxTitle)
    text: root.shownTitle !== "" ? root.shownTitle : "Reproduciendo"
    textFormat: Text.PlainText
    elide: Text.ElideRight
    maximumLineCount: 1
    color: Theme.fg
    opacity: root.playing ? 1 : 0.6
    Behavior on opacity { NumberAnimation { duration: 150 } }
    font { family: Theme.fontFamily; pixelSize: 12; weight: 600 }

    Rectangle {
      z: -1
      anchors { fill: parent; leftMargin: -5; rightMargin: -8; topMargin: -3; bottomMargin: -3 }
      radius: height / 2
      color: Theme.fg
      opacity: titleArea.pressed ? 0.2 : titleArea.containsMouse || root.held ? 0.1 : 0
      Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    MouseArea {
      id: titleArea
      anchors { fill: parent; leftMargin: -5; rightMargin: -13; topMargin: -6; bottomMargin: -6 }
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.titleClicked()
    }
  }
}
