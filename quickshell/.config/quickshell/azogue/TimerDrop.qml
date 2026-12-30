import QtQuick

// The countdown in progress: a small pill with the time left, beside the main one or beside
// the music. With the cursor on it, it can be paused or cancelled. See SideDrop.qml.
SideDrop {
  id: root

  property bool running: false
  property int total: 0 // seconds it was set to, 0 = there is none
  property int remaining: 0
  property string time: ""
  signal toggleRequested()
  signal cancelRequested()

  active: running || remaining > 0

  // keeps the last one while it's swallowed
  property string shownTime: ""
  onTimeChanged: if (total > 0) shownTime = time

  DropButton {
    // timer; pause or play when it can be clicked
    icon: String.fromCodePoint(!root.running ? 0xed46 : root.hovered ? 0xed45 : 0xef93)
    tint: root.running ? Theme.timerRunningFg : Theme.fg
    onClicked: root.toggleRequested()
  }
  Text {
    anchors.verticalCenter: parent.verticalCenter
    text: root.shownTime
    color: Theme.fg
    opacity: root.running ? 1 : 0.6
    Behavior on opacity { NumberAnimation { duration: 120 } }
    font { family: Theme.fontFamily; pixelSize: 12; weight: 600 }
  }
  DropButton {
    icon: String.fromCodePoint(0xeb55) // x
    tint: Theme.fg4
    onClicked: root.cancelRequested()
  }
  rightPadding: 6
}
