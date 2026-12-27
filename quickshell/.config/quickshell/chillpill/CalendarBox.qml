import Quickshell
import Quickshell.Io
import QtQuick

// The month, as a square block of the general menu. A click on its title goes back to today.
// With holidays on (Config), their days are marked and the title tells which one it is.
Rectangle {
  id: root

  property bool active: false // the menu is open
  property date now: new Date()
  property int viewYear: now.getFullYear()
  property int viewMonth: now.getMonth()
  readonly property var months: ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
  readonly property bool atToday: viewYear === now.getFullYear() && viewMonth === now.getMonth()

  height: width
  radius: 16
  color: Theme.bg2

  function resetView(): void { viewYear = now.getFullYear(); viewMonth = now.getMonth() }
  function go(delta): void {
    const d = new Date(viewYear, viewMonth + delta, 1)
    viewYear = d.getFullYear()
    viewMonth = d.getMonth()
  }
  // always opens on today
  onActiveChanged: if (active) { resetView(); if (holidaysEnabled) holidaysFile.reload() }

  // --- holidays, kept on disk by year ---
  property var holidays: ({}) // "YYYY-M-D" -> name
  property string hoveredHoliday: ""
  readonly property bool holidaysEnabled: Config.holidaysUsable()
  readonly property string cachePath: holidaysEnabled
    ? Quickshell.env("HOME") + "/.cache/chillpill-shell/" + Config.holidaysCacheName(viewYear) : ""
  property bool fetchFailed: false
  onCachePathChanged: { fetchFailed = false; holidays = {}; hoveredHoliday = "" }

  FileView {
    id: holidaysFile
    path: root.cachePath
    printErrors: false
    onLoaded: { try { root.holidays = JSON.parse(text()) } catch (e) { root.holidays = {} } }
    onLoadFailed: if (root.active && root.holidaysEnabled && !root.fetchFailed) fetcher.running = true
  }
  Process {
    id: fetcher
    command: {
      const args = [Quickshell.shellDir + "/scripts/calendar_events.py", Config.country.trim(), String(root.viewYear), root.cachePath]
      if (Config.holidaysAllCategories) args.push("--all")
      else if (Config.holidaysCategories.trim()) args.push("--categories", Config.holidaysCategories.trim())
      if (Config.holidaysSubdiv.trim()) args.push("--subdiv", Config.holidaysSubdiv.trim())
      return args
    }
    onExited: (code) => { root.fetchFailed = code !== 0; if (code === 0) holidaysFile.reload() }
  }

  // clicks stay here (the menu closes with the ones outside its blocks); the wheel changes month
  MouseArea { anchors.fill: parent; onWheel: (wheel) => root.go(wheel.angleDelta.y > 0 ? -1 : 1) }

  component Arrow: Item {
    id: arrow
    property string icon
    signal clicked()
    width: 28
    height: 28
    Rectangle {
      anchors.fill: parent
      radius: 14
      color: Theme.bg4
      opacity: arrowArea.containsMouse ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    Text {
      anchors.centerIn: parent
      text: arrow.icon
      color: Theme.fg4
      scale: arrowArea.pressed ? 0.8 : 1
      font { family: Theme.iconFontFamily; pixelSize: 15 }
    }
    MouseArea {
      id: arrowArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: arrow.clicked()
    }
  }

  Item {
    id: head
    x: 8
    y: 8
    width: parent.width - 16
    height: 28
    Arrow { icon: String.fromCodePoint(0xea60); onClicked: root.go(-1) } // chevron-left
    Arrow { anchors.right: parent.right; icon: String.fromCodePoint(0xea61); onClicked: root.go(1) }
    Text {
      anchors.centerIn: parent
      width: parent.width - 60
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      text: root.hoveredHoliday || root.months[root.viewMonth] + " " + root.viewYear
      color: root.atToday || root.hoveredHoliday ? Theme.fg : Theme.accent
      font { family: Theme.fontFamily; pixelSize: 12; weight: 700 }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.resetView() }
    }
  }

  Grid {
    id: days
    // six weeks always, so the month never changes the size of its days
    readonly property int first: new Date(root.viewYear, root.viewMonth, 1).getDay()
    readonly property int count: new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
    readonly property real cellW: width / 7
    readonly property real cellH: (parent.height - y - 8) / 7
    x: 10
    y: 40
    width: parent.width - 20
    columns: 7

    Repeater {
      model: ["D", "L", "M", "M", "J", "V", "S"]
      Text {
        required property string modelData
        width: days.cellW
        height: days.cellH
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: modelData
        color: Theme.fg5
        font { family: Theme.fontFamily; pixelSize: 9; weight: 700 }
      }
    }
    Repeater {
      model: 42
      Item {
        id: cell
        required property int index
        readonly property int day: index - days.first + 1
        readonly property bool inMonth: day >= 1 && day <= days.count
        readonly property bool today: inMonth && root.atToday && day === root.now.getDate()
        readonly property string holiday: inMonth ? root.holidays[root.viewYear + "-" + (root.viewMonth + 1) + "-" + day] || "" : ""
        width: days.cellW
        height: days.cellH
        Rectangle {
          anchors.centerIn: parent
          width: Math.min(parent.width, parent.height) - 1
          height: width
          radius: width / 2
          visible: cell.today || cell.holiday !== ""
          color: cell.today ? Theme.accent : Theme.bg5
        }
        Text {
          anchors.centerIn: parent
          // the days around the month, dimmed
          text: new Date(root.viewYear, root.viewMonth, cell.day).getDate()
          color: cell.today ? Theme.wsActiveFg : Theme.fg
          opacity: cell.inMonth ? 1 : 0.25
          font { family: Theme.fontFamily; pixelSize: 10; weight: cell.today || cell.holiday ? 700 : 400 }
        }
        HoverHandler {
          enabled: cell.holiday !== ""
          onHoveredChanged: root.hoveredHoliday = hovered ? cell.holiday : ""
        }
      }
    }
  }
}
