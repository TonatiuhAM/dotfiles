import QtQuick
import QtQuick.Layouts

// Audio output list, shown inside the cc box (see shell.qml).
// Same structure as BluetoothPanel: Item + shown + closeRequested, host owns open state.
Item {
  id: panel

  property bool shown: false
  signal closeRequested()
  property var volumeModule: null // Volume.qml of the bar, null without it

  // Keys needs active focus
  focus: shown

  readonly property color accent: Theme.netConnected

  function moveSelection(delta) {
    if (list.count === 0) return
    list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + delta))
  }

  function activateSelected() {
    const node = AudioOutputs.sinks[list.currentIndex]
    if (node) AudioOutputs.select(node)
  }

  function openPanel() {
    list.currentIndex = Math.max(0, AudioOutputs.sinks.indexOf(AudioOutputs.current))
    // the Loader is asynchronous, so this can run before the panel is in a
    // window: a focus request now would be dropped
    Qt.callLater(() => panel.forceActiveFocus())
  }

  onShownChanged: if (shown) openPanel()
  // a Loader can build this already-open, and then shown never "changes"
  Component.onCompleted: if (shown) openPanel()

  // keep clicks off the cc and the box below
  MouseArea { anchors.fill: parent; enabled: panel.shown }

  Keys.onUpPressed: moveSelection(-1)
  Keys.onDownPressed: moveSelection(1)
  Keys.onReturnPressed: activateSelected()
  Keys.onEnterPressed: activateSelected()
  Keys.onEscapePressed: closeRequested()

  ColumnLayout {
    anchors.fill: parent
    spacing: 10
    opacity: panel.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutExpo } }

    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      Rectangle {
        implicitWidth: 25
        implicitHeight: 25
        radius: 15
        color: backArea.containsMouse ? Theme.bg4 : Theme.bg2

        Text {
          anchors.centerIn: parent
          text: "" // nf-fa-chevron_left
          color: backArea.containsMouse ? Theme.fg : Theme.fg4
          font { family: Theme.nerdFontFamily; pixelSize: 12 }
        }

        MouseArea {
          id: backArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.closeRequested()
        }
      }

      Text {
        text: "Sonido"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 16 }
      }

      Item { Layout.fillWidth: true }
    }

    // volume: the icon mutes, the bar drags
    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 30
      Layout.leftMargin: 8
      Layout.rightMargin: 8
      spacing: 12
      visible: panel.volumeModule !== null
      readonly property bool muted: panel.volumeModule ? panel.volumeModule.muted : false
      readonly property real level: panel.volumeModule ? panel.volumeModule.intendedVol : 0
      id: volumeRow

      Text {
        text: panel.volumeModule ? panel.volumeModule.icon : ""
        color: volumeRow.muted ? Theme.mutedFg : Theme.fg
        Layout.preferredWidth: 20
        font { family: Theme.iconFontFamily; pixelSize: 18 }
        MouseArea {
          anchors { fill: parent; margins: -6 }
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.volumeModule.toggleMute()
        }
      }

      Rectangle {
        id: track
        Layout.fillWidth: true
        Layout.preferredHeight: 10
        radius: 5
        color: Theme.bg4
        Rectangle {
          width: Math.max(parent.height, parent.width * Math.min(1, volumeRow.level / Config.maxVolume))
          height: parent.height
          radius: parent.radius
          color: volumeRow.muted ? Theme.fg5 : Theme.accent
          Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
          Behavior on color { ColorAnimation { duration: 150 } }
        }
        MouseArea {
          anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
          cursorShape: Qt.PointingHandCursor
          function set(x) {
            panel.volumeModule.setVolume(Math.round(Math.max(0, Math.min(1, x / width)) * Config.maxVolume))
          }
          onPressed: (mouse) => set(mouse.x)
          onPositionChanged: (mouse) => { if (pressed) set(mouse.x) }
        }
      }

      Text {
        text: volumeRow.level + "%"
        color: volumeRow.muted ? Theme.fg5 : Theme.fg
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: 36
        font { family: Theme.fontFamily; pixelSize: 12; weight: 600 }
      }
    }

    ListView {
      id: list
      Layout.fillWidth: true
      Layout.fillHeight: true
      clip: true
      spacing: 6
      boundsBehavior: Flickable.StopAtBounds
      model: AudioOutputs.sinks

      Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: "No hay salidas de audio"
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: 11 }
      }

      delegate: Rectangle {
        id: row
        required property var modelData
        required property int index
        readonly property bool active: modelData.name === AudioOutputs.currentName

        width: ListView.view.width
        height: 42
        radius: 16
        color: ListView.isCurrentItem ? Theme.bg4 : (rowArea.containsMouse ? Theme.bg3 : Theme.rowBg)
        scale: rowArea.pressed ? 0.985 : 1

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        Text {
          id: rowIcon
          anchors.left: parent.left
          anchors.leftMargin: 16
          anchors.verticalCenter: parent.verticalCenter
          text: AudioOutputs.iconOf(row.modelData)
          color: row.active ? panel.accent : Theme.fg4
          font { family: Theme.nerdFontFamily; pixelSize: 14 }
          Behavior on color { ColorAnimation { duration: 200 } }
        }

        Column {
          anchors.left: rowIcon.right
          anchors.leftMargin: 14
          anchors.right: rowCheck.left
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            text: AudioOutputs.labelOf(row.modelData)
            color: Theme.fg
            elide: Text.ElideRight
            font { family: Theme.fontFamily; pixelSize: 11; weight: row.active ? 500 : 300 }
          }

          Text {
            width: parent.width
            text: AudioOutputs.detailOf(row.modelData)
            color: Theme.fg4
            elide: Text.ElideRight
            font { family: Theme.fontFamily; pixelSize: 9 }
          }
        }

        Text {
          id: rowCheck
          anchors.right: parent.right
          anchors.rightMargin: 16
          anchors.verticalCenter: parent.verticalCenter
          visible: row.active
          text: "" // nf-fa-check
          color: panel.accent
          font { family: Theme.nerdFontFamily; pixelSize: 12 }
        }

        MouseArea {
          id: rowArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            list.currentIndex = row.index
            AudioOutputs.select(row.modelData)
          }
        }
      }
    }
  }
}
