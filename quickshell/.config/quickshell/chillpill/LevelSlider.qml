import QtQuick

// A level that is dragged or moved with the wheel, with an icon that mutes. Used by the sound
// panel for the output, the microphone and each app.
Item {
  id: root

  property string icon
  property string iconFont: Theme.iconFontFamily
  property string image      // instead of the icon, e.g. an app's own
  property string label      // optional line above the bar
  property real level: 0     // percent
  property real max: 100
  property bool muted: false
  property bool active: true // false: there is nothing to change
  signal moved(real percent)
  signal muteToggled()

  // what the hand says while dragging: the real level takes a moment to follow
  property real held: -1
  readonly property real shownLevel: held >= 0 ? held : level

  implicitHeight: label !== "" ? 42 : 34
  opacity: active ? 1 : 0.45
  enabled: active

  function step(delta): void { moved(Math.max(0, Math.min(max, Math.round(level + delta)))) }

  Item {
    id: badge
    width: 24
    height: 24
    anchors.verticalCenter: parent.verticalCenter
    scale: badgeArea.pressed ? 0.88 : badgeArea.containsMouse ? 1.1 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }
    Image {
      id: picture
      anchors.fill: parent
      source: root.image
      sourceSize: Qt.size(48, 48)
      asynchronous: true
      mipmap: true
      visible: status === Image.Ready
      opacity: root.muted ? 0.35 : 1
      Behavior on opacity { NumberAnimation { duration: 150 } }
    }
    Text {
      anchors.centerIn: parent
      visible: !picture.visible
      text: root.icon
      color: root.muted ? Theme.mutedFg : Theme.fg
      font { family: root.iconFont; pixelSize: 18 }
    }
    MouseArea {
      id: badgeArea
      anchors { fill: parent; margins: -5 }
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.muteToggled()
    }
  }

  Text {
    id: title
    visible: root.label !== ""
    anchors { left: track.left; right: track.right; bottom: track.top; bottomMargin: 6 }
    text: root.label
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: root.muted ? Theme.fg5 : Theme.fg
    font { family: Theme.fontFamily; pixelSize: 11; weight: 500 }
  }

  Rectangle {
    id: track
    anchors { left: badge.right; leftMargin: 12; right: figure.left; rightMargin: 8 }
    y: root.label !== "" ? 26 : (root.height - height) / 2
    height: 8
    radius: 4
    color: Theme.bg5
    Rectangle {
      width: root.shownLevel <= 0 ? 0 : Math.max(height, parent.width * Math.min(1, root.shownLevel / root.max))
      height: parent.height
      radius: parent.radius
      color: root.muted ? Theme.fg5 : Theme.accent
      Behavior on width { enabled: root.held < 0; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: 150 } }
    }
    MouseArea {
      anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
      cursorShape: Qt.PointingHandCursor
      preventStealing: true // or the list would scroll instead
      function set(x): void {
        root.held = Math.round(Math.max(0, Math.min(1, x / width)) * root.max)
        root.moved(root.held)
      }
      onPressed: (mouse) => { settle.stop(); set(mouse.x) }
      onPositionChanged: (mouse) => { if (pressed) set(mouse.x) }
      onReleased: settle.restart()
      onCanceled: settle.restart()
      onWheel: (wheel) => root.step(wheel.angleDelta.y > 0 ? 5 : -5)
    }
    Timer { id: settle; interval: 200; onTriggered: root.held = -1 }
  }

  Text {
    id: figure
    anchors { right: parent.right; verticalCenter: track.verticalCenter }
    width: 36
    horizontalAlignment: Text.AlignRight
    text: Math.round(root.shownLevel) + "%"
    color: root.muted ? Theme.fg5 : Theme.fg
    font { family: Theme.fontFamily; pixelSize: 11; weight: 600 }
  }
}
