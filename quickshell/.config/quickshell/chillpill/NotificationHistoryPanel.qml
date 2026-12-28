import QtQuick

// The notification history as a panel of the pill: one card per app with the latest one,
// which opens to show the rest. A click on any of them goes back to where it came from.
Item {
  id: root

  required property var module // NotificationModule
  readonly property var history: module.history
  property date now: new Date()
  property bool shown: false
  signal closeRequested()

  property int tab: 0
  property string expanded: "" // key of the open card
  readonly property var tabs: ["Todas", "Hoy", "Ayer", "Antes"]

  // height it would like to have. In steps, the pill animates it
  readonly property real wantedHeight: {
    if (groups.length === 0) return 200
    const cards = groups.reduce((sum, g) => sum + 76 + (g.items[0].body !== "" ? 14 : 0), 0)
    return expanded !== "" ? 420 : Math.max(200, Math.min(420, 100 + cards))
  }

  readonly property var filtered: {
    const day = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
    const before = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1).getTime()
    return history.items.filter(i => tab === 0 || (tab === 1 && i.time >= day)
      || (tab === 2 && i.time < day && i.time >= before) || (tab === 3 && i.time < before))
  }
  // [{ key, name, items }], the app with the newest one first
  readonly property var groups: {
    const map = new Map()
    for (const i of filtered) {
      if (!map.has(i.key)) map.set(i.key, { key: i.key, name: i.name, items: [] })
      map.get(i.key).items.push(i)
    }
    return Array.from(map.values())
  }
  onGroupsChanged: sync(groupModel, groups.map(g => g.key))
  Component.onCompleted: sync(groupModel, groups.map(g => g.key))

  // changes the model as little as possible, so what stays moves instead of being rebuilt
  function sync(model, keys): void {
    for (let i = model.count - 1; i >= 0; i--)
      if (!keys.includes(model.get(i).key)) model.remove(i)
    for (let i = 0; i < keys.length; i++) {
      let at = i
      while (at < model.count && model.get(at).key !== keys[i]) at++
      if (at === model.count) model.insert(i, { key: keys[i] })
      else if (at !== i) model.move(at, i, 1)
    }
  }

  function ago(time): string {
    const min = Math.floor((now.getTime() - time) / 60000)
    if (min < 1) return "ahora"
    if (min < 60) return "hace " + min + " min"
    const d = new Date(time)
    if (d.toDateString() === now.toDateString()) return "hace " + Math.floor(min / 60) + " h"
    const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1)
    if (d.toDateString() === yesterday.toDateString()) return "ayer " + Qt.formatTime(d, Config.clockFormat)
    return d.getDate() + " " + ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"][d.getMonth()]
  }

  function open(item): void {
    closeRequested()
    module.openFromHistory(item)
  }

  property bool forward: true // where the tab mark is heading. Set before it moves
  function go(to): void {
    if (to < 0 || to >= tabs.length) return
    forward = to > tab
    tab = to
  }

  onShownChanged: if (shown) { go(0); expanded = ""; list.contentY = 0; forceActiveFocus() }
  onTabChanged: expanded = ""
  focus: true
  Keys.onEscapePressed: closeRequested()
  Keys.onLeftPressed: go(tab - 1)
  Keys.onRightPressed: go(tab + 1)
  Keys.onUpPressed: list.flick(0, 700)
  Keys.onDownPressed: list.flick(0, -700)

  component IconButton: Rectangle {
    id: button
    property string icon
    property bool on: false
    property color onColor: Theme.accent
    signal clicked()
    width: 26
    height: 26
    radius: 13
    color: on ? onColor : area.containsMouse ? Theme.focusBg : Theme.bg2
    scale: area.pressed ? 0.9 : 1
    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 90 } }
    Text {
      anchors.centerIn: parent
      text: button.icon
      color: button.on ? Theme.wsActiveFg : Theme.fg
      font { family: Theme.iconFontFamily; pixelSize: 14 }
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }

  // --- title ---
  Text {
    x: 6
    height: 26
    verticalAlignment: Text.AlignVCenter
    text: root.history.dnd ? "No molestar" : "Notificaciones"
    color: Theme.fg
    font { family: Theme.fontFamily; pixelSize: 13; weight: 700 }
  }
  Row {
    anchors.right: parent.right
    spacing: 6
    IconButton {
      icon: String.fromCodePoint(root.history.dnd ? 0xece9 : 0xea35) // bell-off, bell
      on: root.history.dnd
      onClicked: root.history.dnd = !root.history.dnd
    }
    IconButton {
      visible: root.groups.length > 0
      icon: String.fromCodePoint(0xeb41) // trash
      onClicked: root.module.forget(root.filtered.map(i => i.id))
    }
  }

  // --- tabs: the mark flows like a drop, its front edge goes faster than its back ---
  Rectangle {
    id: tabBar
    y: 36
    width: parent.width
    height: 28
    radius: 14
    color: Theme.bg2
    readonly property real cell: width / root.tabs.length

    Rectangle {
      id: mark
      property real from: root.tab * tabBar.cell
      property real to: (root.tab + 1) * tabBar.cell
      Behavior on from { NumberAnimation { duration: root.forward ? 340 : 190; easing.type: Easing.OutCubic } }
      Behavior on to { NumberAnimation { duration: root.forward ? 190 : 340; easing.type: Easing.OutCubic } }
      x: from + 2
      y: 2
      width: Math.max(height, to - from - 4)
      height: parent.height - 4
      radius: height / 2
      color: Theme.accent
    }
    Repeater {
      model: root.tabs
      Text {
        required property int index
        required property string modelData
        x: index * tabBar.cell
        width: tabBar.cell
        height: tabBar.height
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: modelData
        color: root.tab === index ? Theme.wsActiveFg : Theme.fg4
        Behavior on color { ColorAnimation { duration: 160 } }
        font { family: Theme.fontFamily; pixelSize: 10; weight: 600 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.go(parent.index) }
      }
    }
  }

  // --- nothing to show ---
  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    y: 92
    spacing: 8
    opacity: root.groups.length === 0 ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120 } }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: String.fromCodePoint(0xeff1) // bell-z
      color: Theme.fg5
      font { family: Theme.iconFontFamily; pixelSize: 30 }
    }
    Text {
      text: root.tab === 0 ? "No hay notificaciones" : "Nada por aquí"
      color: Theme.fg5
      font { family: Theme.fontFamily; pixelSize: 11 }
    }
  }

  // --- cards ---
  ListModel { id: groupModel }

  ListView {
    id: list
    anchors { fill: parent; topMargin: 74 }
    model: groupModel
    spacing: 8
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 2000
    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 } NumberAnimation { property: "scale"; from: 0.92; to: 1; duration: 120; easing.type: Easing.OutCubic } }
    remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 160 } NumberAnimation { property: "scale"; to: 0.92; duration: 160; easing.type: Easing.InCubic } }
    displaced: Transition { NumberAnimation { property: "y"; duration: 160; easing.type: Easing.InOutCubic } NumberAnimation { properties: "opacity,scale"; to: 1; duration: 120 } }

    delegate: Rectangle {
      id: card
      required property string key
      // keeps the last contents while it leaves
      property var group: ({ name: "", items: [] })
      readonly property var live: root.groups.find(g => g.key === key)
      onLiveChanged: if (live) group = live
      onGroupChanged: root.sync(rowModel, group.items.slice(0, 40).map(i => i.id))
      Component.onCompleted: if (live) group = live

      readonly property bool open: root.expanded === key
      readonly property bool muted: root.history.muted.includes(key)
      readonly property bool many: group.items.length > 1

      width: ListView.view.width
      height: head.height + rows.height + 8
      radius: 16
      color: Theme.bg2
      clip: true

      ListModel { id: rowModel }

      Item {
        id: head
        width: parent.width
        height: 32

        MouseArea {
          anchors.fill: parent
          enabled: card.many
          cursorShape: card.many ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: root.expanded = card.open ? "" : card.key
        }

        Row {
          x: 14
          height: parent.height
          spacing: 6
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: card.group.name
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, 150)
            elide: Text.ElideRight
            color: Theme.fg4
            font { family: Theme.fontFamily; pixelSize: 10; weight: 600 }
          }
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "·  " + (card.group.items.length > 0 ? root.ago(card.group.items[0].time) : "")
            color: Theme.fg5
            font { family: Theme.fontFamily; pixelSize: 9 }
          }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: card.many
            width: Math.max(height, count.implicitWidth + 10)
            height: 15
            radius: 7.5
            color: Theme.accent
            Text {
              id: count
              anchors.centerIn: parent
              text: card.group.items.length
              color: Theme.wsActiveFg
              font { family: Theme.fontFamily; pixelSize: 9; weight: 700 }
            }
          }
        }

        Row {
          anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
          spacing: 2
          IconButton {
            width: 22; height: 22
            color: "transparent"
            visible: card.many
            icon: String.fromCodePoint(0xea5f) // chevron-down
            rotation: card.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } }
            onClicked: root.expanded = card.open ? "" : card.key
          }
          // muted: it only goes to this list, without a toast or a sound
          IconButton {
            width: 22; height: 22
            color: "transparent"
            opacity: card.muted ? 1 : 0.55
            icon: String.fromCodePoint(card.muted ? 0xece9 : 0xea35)
            onClicked: root.history.setMuted(card.key, !card.muted)
          }
          IconButton {
            width: 22; height: 22
            color: "transparent"
            opacity: 0.55
            icon: String.fromCodePoint(0xeb41)
            onClicked: root.module.forget(card.group.items.map(i => i.id))
          }
        }
      }

      Column {
        id: rows
        y: head.height
        width: parent.width
        Repeater {
          model: rowModel
          delegate: Item {
            id: row
            required property string key
            required property int index
            property var item: ({ summary: "", body: "", image: "", appIcon: "", time: 0, count: 1 })
            readonly property var live: card.group.items.find(i => i.id === key)
            onLiveChanged: if (live) item = live
            Component.onCompleted: if (live) item = live
            property bool leaving: false
            readonly property bool visibleRow: !leaving && (index === 0 || card.open)

            width: rows.width
            height: visibleRow ? Math.max(44, texts.implicitHeight + 14) : 0
            opacity: visibleRow ? 1 : 0
            visible: height > 0
            clip: true
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } }
            Behavior on opacity { NumberAnimation { duration: 120 } }

            Rectangle {
              anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
              radius: 12
              color: Theme.focusBg
              opacity: rowHover.hovered ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            HoverHandler { id: rowHover }
            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onClicked: (mouse) => { if (mouse.button === Qt.LeftButton) root.open(row.item); else row.drop() }
            }

            function drop(): void {
              if (card.group.items.length === 1) { root.module.forget([key]); return } // the whole card goes
              leaving = true
              dropTimer.start()
            }
            Timer { id: dropTimer; interval: 170; onTriggered: root.module.forget([row.key]) }

            Item {
              x: 14
              y: 7
              width: 30
              height: 30
              Image {
                id: picture
                anchors.fill: parent
                readonly property string photo: root.module.iconSource(row.item.image, "")
                property bool failed: false
                onPhotoChanged: failed = false
                onStatusChanged: if (status === Image.Error && !failed) Qt.callLater(() => { picture.failed = true })
                source: photo && !failed ? photo : root.module.appIconSource(row.item)
                sourceSize: Qt.size(60, 60)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                mipmap: true
                visible: status === Image.Ready
              }
              Text {
                anchors.centerIn: parent
                visible: !picture.visible
                text: String.fromCodePoint(0xea35)
                color: Theme.fg4
                font { family: Theme.iconFontFamily; pixelSize: 18 }
              }
            }

            Column {
              id: texts
              x: 54
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - x - 40
              spacing: 2
              Text {
                width: parent.width
                text: row.item.summary + (row.item.count > 1 ? "  ×" + row.item.count : "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.fg
                font { family: Theme.fontFamily; pixelSize: 11; weight: 700 }
              }
              Text {
                width: parent.width
                visible: row.item.body !== ""
                text: root.module.bodyText(row.item.body, true)
                textFormat: Text.StyledText
                linkColor: Theme.accent
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: Theme.fg4
                font { family: Theme.fontFamily; pixelSize: 10 }
              }
            }

            Text {
              anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 9 }
              visible: card.open && !rowHover.hovered
              text: Qt.formatTime(new Date(row.item.time), "h:mm")
              color: Theme.fg5
              font { family: Theme.fontFamily; pixelSize: 9 }
            }
            Text {
              anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 7 }
              visible: rowHover.hovered
              text: String.fromCodePoint(0xeb55) // x
              color: dropArea.containsMouse ? Theme.fg : Theme.fg5
              font { family: Theme.iconFontFamily; pixelSize: 13 }
              MouseArea {
                id: dropArea
                anchors { fill: parent; margins: -5 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.drop()
              }
            }
          }
        }
      }
    }
  }
}
