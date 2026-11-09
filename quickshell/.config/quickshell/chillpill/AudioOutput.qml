import QtQuick
import QtQuick.Layouts

// Pill module: shows the active audio output, click opens the list to switch it.
Item {
  id: root
  signal panelToggleRequested()

  implicitWidth: content.implicitWidth
  implicitHeight: content.implicitHeight

  RowLayout {
    id: content
    anchors.fill: parent
    spacing: 4 * Config.paddingScale

    Text {
      text: AudioOutputs.iconOf(AudioOutputs.current)
      color: AudioOutputs.current ? Theme.netFg : Theme.netFgOff
      font { family: Theme.nerdFontFamily; pixelSize: 12 * Config.pillScale }
    }

    Text {
      text: AudioOutputs.labelOf(AudioOutputs.current)
      color: Theme.fg
      elide: Text.ElideRight
      Layout.maximumWidth: 90 * Config.pillScale
      font { family: Theme.fontFamily; pixelSize: 10 * Config.pillScale; weight: 500 }
    }
  }

  // Takes the click for itself: otherwise the box's MouseArea underneath also gets it
  // and would close the control center that this panel opens inside. Left button only,
  // so right and middle click still reach the box.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton
    cursorShape: Qt.PointingHandCursor
    onClicked: root.panelToggleRequested()
  }
}
