import QtQuick

// Small round button for the drops beside the pill.
Item {
  id: control
  property string icon
  property color tint: Theme.fg
  property bool usable: true
  signal clicked()
  width: 21
  height: 21
  anchors.verticalCenter: parent ? parent.verticalCenter : undefined

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: Theme.fg
    opacity: !control.usable ? 0 : area.pressed ? 0.22 : area.containsMouse ? 0.12 : 0
    Behavior on opacity { NumberAnimation { duration: 120 } }
  }
  Text {
    anchors.centerIn: parent
    text: control.icon
    color: control.tint
    opacity: control.usable ? 1 : 0.35
    font { family: Theme.iconFontFamily; pixelSize: 14 }
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    enabled: control.usable
    cursorShape: Qt.PointingHandCursor
    onClicked: control.clicked()
  }
}
