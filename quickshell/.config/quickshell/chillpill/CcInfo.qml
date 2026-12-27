import Quickshell
import QtQuick

// What the control center tells: who and since when, date and weather, and how the computer
// and its wireless devices are doing. Two pieces: `header` goes above the buttons, `stats` below.
Item {
  id: root

  property bool active: false // only reads while the menu is open
  property alias header: headerBlock
  property alias stats: statsBlock
  readonly property int gap: 8

  signal powerRequested()
  signal dateClicked()
  signal weatherClicked()

  SystemUsage { id: usage; active: root.active }

  // batteries of the wireless mouse and keyboard. Also read once at startup, so the menu
  // doesn't open without them and then make room
  property var devices: []
  property bool devicesKnown: false
  Loader {
    id: batteries
    visible: false
    active: root.active || !root.devicesKnown
    sourceComponent: DongleBattery { pollSeconds: 10 }
  }
  Connections {
    target: batteries.item
    function onDevicesChanged() { root.devices = batteries.item.devices; root.devicesKnown = true }
  }
  Timer { interval: 10000; running: true; onTriggered: root.devicesKnown = true }

  readonly property var days: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
  readonly property var months: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]

  function uptimeText(seconds): string {
    const min = Math.floor(seconds / 60), h = Math.floor(min / 60), d = Math.floor(h / 24)
    if (min < 1) return "Recién encendida"
    return "Encendida hace " + (d > 0 ? d + " d " + h % 24 + " h" : h > 0 ? h + " h " + min % 60 + " min" : min + " min")
  }

  component Block: Rectangle {
    id: block
    property bool clickable: false
    signal clicked()
    height: 50
    radius: 16
    color: clickable && area.containsMouse ? Theme.bg4 : Theme.bg2
    scale: area.pressed ? 0.96 : 1
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }
    MouseArea {
      id: area
      anchors.fill: parent
      enabled: block.clickable
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: block.clicked()
    }
  }

  component TwoLines: Column {
    property string first
    property string second
    spacing: 2
    Text {
      width: parent.width
      text: parent.first
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: 12; weight: 700 }
    }
    Text {
      width: parent.width
      text: parent.second
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: 9 }
    }
  }

  // icon and figure, a line that fills up, and what it is
  component Stat: Block {
    id: stat
    property string icon
    property string iconFont: Theme.iconFontFamily
    property string value
    property string label
    property real level: 0
    property color tint: Theme.accent
    width: (statsBlock.width - (statsBlock.children.length - 2) * root.gap) / Math.max(1, statsBlock.children.length - 1)

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      y: 7
      spacing: 5
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: stat.icon
        color: stat.tint
        font { family: stat.iconFont; pixelSize: 13 }
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: stat.value
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 11; weight: 700 }
      }
    }
    Rectangle {
      x: 12
      y: 26
      width: parent.width - 24
      height: 3
      radius: 1.5
      color: Theme.bg5
      Rectangle {
        width: parent.width * Math.max(0, Math.min(1, stat.level))
        height: parent.height
        radius: parent.radius
        color: stat.tint
        Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 200 } }
      }
    }
    Text {
      x: 4
      y: 33
      width: parent.width - 8
      horizontalAlignment: Text.AlignHCenter
      text: stat.label
      elide: Text.ElideRight
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: 9 }
    }
  }

  function levelColor(used, warn, bad) { return used >= bad ? Theme.danger : used >= warn ? Theme.warnMed : Theme.accent }

  Column {
    id: headerBlock
    width: root.width
    spacing: root.gap

    Row {
      spacing: root.gap
      Block {
        width: headerBlock.width - height - root.gap
        TwoLines {
          anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
          first: Quickshell.env("USER") || ""
          second: root.uptimeText(usage.uptime)
        }
      }
      // opens the menu to lock, sleep, restart or shut down
      Block {
        width: height
        clickable: true
        onClicked: root.powerRequested()
        Text {
          anchors.centerIn: parent
          text: String.fromCodePoint(0xeb0d) // power
          color: Theme.danger
          font { family: Theme.iconFontFamily; pixelSize: 19 }
        }
      }
    }

    Row {
      spacing: root.gap
      Block {
        width: (headerBlock.width - root.gap) * 0.56
        clickable: true
        onClicked: root.dateClicked()
        TwoLines {
          anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
          first: root.days[clock.date.getDay()]
          second: clock.date.getDate() + " de " + root.months[clock.date.getMonth()] + " de " + clock.date.getFullYear()
        }
      }
      Block {
        width: (headerBlock.width - root.gap) * 0.44
        clickable: true
        onClicked: root.weatherClicked()
        Text {
          id: sky
          x: 14
          width: 24
          anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: Text.AlignHCenter
          text: WeatherModule.iconGlyph
          color: WeatherModule.iconColor
          font { family: Theme.nerdFontFamily; pixelSize: 19 }
        }
        TwoLines {
          anchors { left: sky.right; leftMargin: 10; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
          first: WeatherModule.hasData ? Math.round(WeatherModule.temp) + WeatherModule.tempUnit : "--"
          second: WeatherModule.hasData ? WeatherModule.summary : WeatherModule.loading ? "Cargando" : "Sin datos"
        }
      }
    }
  }

  Row {
    id: statsBlock
    width: root.width
    spacing: root.gap

    Stat {
      icon: String.fromCodePoint(0xef8e) // cpu
      value: Math.round(usage.cpu * 100) + "%"
      label: usage.cpuTemp > 0 ? "CPU " + Math.round(usage.cpuTemp) + " °C" : "CPU"
      level: usage.cpu
      tint: root.levelColor(Math.max(usage.cpu, usage.cpuTemp / 100), 0.75, 0.9)
    }
    Stat {
      icon: String.fromCodePoint(0xeef7) // stack
      value: usage.ramTotal > 0 ? Math.round(100 * usage.ramUsed / usage.ramTotal) + "%" : "--"
      label: "RAM " + usage.ramUsed.toFixed(1) + " GB"
      level: usage.ramTotal > 0 ? usage.ramUsed / usage.ramTotal : 0
      tint: root.levelColor(level, 0.75, 0.9)
    }
    Repeater {
      model: root.devices
      Stat {
        required property var modelData
        readonly property bool known: modelData.percent !== null
        opacity: modelData.online ? 1 : 0.55 // asleep: its last reading
        icon: String.fromCodePoint(modelData.kind === "keyboard" ? 0xebd6 : modelData.kind === "mouse" ? 0xeaf9 : 0xea37)
        value: known ? modelData.percent + "%" : "--"
        label: modelData.charging ? "Cargando" : modelData.kind === "keyboard" ? "Teclado" : modelData.kind === "mouse" ? "Mouse" : modelData.name
        level: known ? modelData.percent / 100 : 0
        tint: modelData.charging ? Theme.ok : !known || modelData.percent > 30 ? Theme.accent : modelData.percent > 15 ? Theme.warnMed : Theme.danger
      }
    }
  }
}
