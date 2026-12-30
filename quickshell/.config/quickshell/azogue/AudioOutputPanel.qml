import QtQuick

// The sound panel, shown inside the cc box (see shell.qml): where it plays and how loud, the
// microphone, and each app that is playing. Item + shown + closeRequested, like BluetoothPanel.
Item {
  id: panel

  property bool shown: false
  signal closeRequested()
  property var volumeModule: null // Volume.qml of the bar, null without it

  // height it would like to have, the pill takes it from here
  readonly property real wantedHeight: Math.min(500, 36 + blocks.implicitHeight)

  readonly property color accent: Theme.netConnected
  property int selected: 0 // output under the arrow keys

  AudioStreams { id: audio }

  focus: shown // Keys needs active focus

  function moveSelection(delta): void {
    selected = Math.max(0, Math.min(AudioOutputs.sinks.length - 1, selected + delta))
    list.contentY = 0
  }
  function activateSelected(): void {
    const node = AudioOutputs.sinks[selected]
    if (node) AudioOutputs.select(node)
  }
  function openPanel(): void {
    selected = Math.max(0, AudioOutputs.sinks.indexOf(AudioOutputs.current))
    list.contentY = 0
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
  Keys.onLeftPressed: output.step(-5)
  Keys.onRightPressed: output.step(5)
  Keys.onReturnPressed: activateSelected()
  Keys.onEnterPressed: activateSelected()
  Keys.onEscapePressed: closeRequested()

  component Block: Rectangle {
    default property alias contents: column.data
    property string title
    width: parent ? parent.width : 0
    height: column.implicitHeight + 20
    radius: 16
    color: Theme.bg2
    Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    clip: true
    Column {
      id: column
      x: 12
      y: 10
      width: parent.width - 24
      spacing: 4
      Text {
        text: parent.parent.title
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: 10; weight: 600 }
      }
    }
  }

  Item {
    anchors.fill: parent
    opacity: panel.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }

    Rectangle {
      id: back
      width: 25
      height: 25
      radius: 13
      color: backArea.containsMouse ? Theme.bg4 : Theme.bg2
      Text {
        anchors.centerIn: parent
        text: "\uf053" // nf-fa-chevron_left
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
      anchors { left: back.right; leftMargin: 10; verticalCenter: back.verticalCenter }
      text: "Sonido"
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: 16 }
    }

    Flickable {
      id: list
      anchors { fill: parent; topMargin: 36 }
      contentHeight: blocks.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height + 1

      Column {
        id: blocks
        width: parent.width
        spacing: 8

        Block {
          title: "Salida"
          LevelSlider {
            id: output
            width: parent.width
            active: panel.volumeModule !== null && panel.volumeModule.ready
            icon: panel.volumeModule ? panel.volumeModule.icon : ""
            level: panel.volumeModule ? panel.volumeModule.intendedVol : 0
            max: Config.maxVolume
            muted: panel.volumeModule ? panel.volumeModule.muted : false
            onMoved: (percent) => { if (active) panel.volumeModule.setVolume(percent) }
            onMuteToggled: panel.volumeModule.toggleMute()
          }
          Repeater {
            model: AudioOutputs.sinks
            delegate: Rectangle {
              id: row
              required property var modelData
              required property int index
              readonly property bool active: modelData.name === AudioOutputs.currentName

              x: -4
              width: parent.width + 8
              height: 38
              radius: 12
              color: rowArea.containsMouse || (panel.selected === index && panel.activeFocus) ? Theme.bg4 : "transparent"
              border.width: 0
              scale: rowArea.pressed ? 0.985 : 1
              Behavior on color { ColorAnimation { duration: 120 } }
              Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

              Text {
                id: rowIcon
                x: 8
                width: 16
                horizontalAlignment: Text.AlignHCenter
                anchors.verticalCenter: parent.verticalCenter
                text: AudioOutputs.iconOf(row.modelData)
                color: row.active ? panel.accent : Theme.fg4
                font { family: Theme.nerdFontFamily; pixelSize: 14 }
              }
              Column {
                anchors { left: rowIcon.right; leftMargin: 16; right: rowCheck.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1
                Text {
                  width: parent.width
                  text: AudioOutputs.labelOf(row.modelData)
                  color: Theme.fg
                  elide: Text.ElideRight
                  font { family: Theme.fontFamily; pixelSize: 11; weight: row.active ? 600 : 400 }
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
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                opacity: row.active ? 1 : 0
                text: "\uf00c" // nf-fa-check
                color: panel.accent
                font { family: Theme.nerdFontFamily; pixelSize: 12 }
              }
              MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { panel.selected = row.index; AudioOutputs.select(row.modelData) }
              }
            }
          }
        }

        Block {
          title: "Micrófono"
          LevelSlider {
            width: parent.width
            active: audio.micReady
            icon: String.fromCodePoint(muted ? 0xed16 : 0xeaf0) // microphone-off, microphone
            label: audio.mic ? audio.mic.description || audio.mic.nickname || audio.mic.name : "No hay micrófono"
            level: audio.micReady ? Math.round(audio.mic.audio.volume * 100) : 0
            muted: audio.micReady && audio.mic.audio.muted
            onMoved: (percent) => audio.setVolume([audio.mic], percent)
            onMuteToggled: audio.toggleMute([audio.mic])
          }
        }

        Block {
          title: "Aplicaciones"
          Repeater {
            // by key: a row survives its app opening or closing streams
            model: audio.apps.map(a => a.key)
            delegate: LevelSlider {
              id: appRow
              required property string modelData
              readonly property var app: audio.apps.find(a => a.key === modelData) || null
              readonly property var first: app && app.nodes.length > 0 ? app.nodes[0] : null
              width: parent.width
              icon: String.fromCodePoint(0xeafc) // music
              image: app ? app.icon : ""
              label: app ? app.name : ""
              level: first && first.audio ? Math.round(first.audio.volume * 100) : 0
              muted: !!app && app.nodes.every(n => n.audio && n.audio.muted)
              onMoved: (percent) => { if (app) audio.setVolume(app.nodes, percent) }
              onMuteToggled: if (app) audio.toggleMute(app.nodes)
            }
          }
          Text {
            visible: audio.apps.length === 0
            height: visible ? 28 : 0
            verticalAlignment: Text.AlignVCenter
            text: "Ninguna aplicación está sonando"
            color: Theme.fg5
            font { family: Theme.fontFamily; pixelSize: 10 }
          }
        }
      }
    }
  }
}
