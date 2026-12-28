import QtQuick
import Quickshell.Services.UPower
import PillBackend

// The buttons of the control center. Those with a panel: a click opens it, and the round icon
// (or a right click) turns the thing on and off, same as the icons in the bar.
Column {
  id: root
  spacing: 8

  signal wifiPanelRequested()
  signal bluetoothPanelRequested()
  signal audioOutputPanelRequested()
  signal notificationsRequested()
  signal colorPickRequested()

  // icon beside the text, for what has a state to tell
  component Tile: Rectangle {
    id: tile
    property string icon
    property string iconFont: Theme.iconFontFamily
    property string label
    property string status
    property bool on: false
    property bool toggles: true
    signal opened()
    signal toggled()

    width: (root.width - 2 * root.spacing) / 3
    height: 50
    radius: 16
    color: area.containsMouse ? Theme.bg4 : Theme.bg2
    scale: area.pressed ? 0.96 : 1
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (mouse) => { if (mouse.button === Qt.RightButton && tile.toggles) tile.toggled(); else tile.opened() }
    }

    Rectangle {
      id: badge
      x: 9
      anchors.verticalCenter: parent.verticalCenter
      width: 30
      height: 30
      radius: 15
      color: tile.on ? Theme.accent : Theme.bg5
      scale: badgeArea.pressed ? 0.88 : badgeArea.containsMouse ? 1.08 : 1
      Behavior on color { ColorAnimation { duration: 180 } }
      Behavior on scale { NumberAnimation { duration: 110 } }
      Text {
        anchors.centerIn: parent
        text: tile.icon
        color: tile.on ? Theme.wsActiveFg : Theme.fg4
        font { family: tile.iconFont; pixelSize: 15 }
      }
      MouseArea {
        id: badgeArea
        anchors.fill: parent
        enabled: tile.toggles
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.toggled()
      }
    }

    Column {
      anchors { left: badge.right; leftMargin: 8; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
      spacing: 1
      Text {
        width: parent.width
        text: tile.label
        elide: Text.ElideRight
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 10; weight: 600 }
      }
      Text {
        width: parent.width
        text: tile.status
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: 9 }
      }
    }
  }

  // icon over its name, for the simple ones
  component SmallTile: Rectangle {
    id: small
    property string icon
    property string label
    property bool on: false
    property bool pressed: smallArea.pressed
    property alias content: smallContent
    property color tint: on ? Theme.accent : Theme.fg4
    signal clicked(var mouse)

    width: (root.width - 4 * root.spacing) / 5
    height: 50
    radius: 16
    color: on ? (smallHover.hovered ? Theme.chipHover(Theme.ccActiveBg) : Theme.ccActiveBg)
              : (smallHover.hovered ? Theme.bg4 : Theme.bg2)
    scale: pressed ? 0.95 : 1
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    Column {
      id: smallContent
      anchors.centerIn: parent
      spacing: 3
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: small.icon
        color: small.tint
        font { family: Theme.iconFontFamily; pixelSize: 17 }
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: small.label
        color: small.on ? Theme.fg : Theme.fg4
        font { family: Theme.fontFamily; pixelSize: 9; weight: 500 }
      }
    }
    HoverHandler { id: smallHover }
    MouseArea {
      id: smallArea
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (mouse) => small.clicked(mouse)
    }
  }

  Row {
    spacing: root.spacing

    Tile {
      icon: String.fromCodePoint(WifiController.enabled ? 0xeb52 : 0xecfa)
      label: "Wi-Fi"
      status: !WifiController.enabled ? "Apagado"
        : WifiController.currentSsid.length > 0 ? WifiController.currentSsid : "Sin red"
      on: WifiController.enabled
      onOpened: root.wifiPanelRequested()
      onToggled: WifiController.setEnabled(!WifiController.enabled)
    }

    Tile {
      icon: String.fromCodePoint(BluetoothController.enabled ? 0xea37 : 0xeceb)
      label: "Bluetooth"
      status: !BluetoothController.enabled ? "Apagado"
        : BluetoothController.currentDeviceName.length > 0 ? BluetoothController.currentDeviceName : "Encendido"
      on: BluetoothController.enabled
      onOpened: root.bluetoothPanelRequested()
      onToggled: BluetoothController.setEnabled(!BluetoothController.enabled)
    }

    Tile {
      icon: AudioOutputs.iconOf(AudioOutputs.current)
      iconFont: Theme.nerdFontFamily
      label: "Salida"
      status: AudioOutputs.labelOf(AudioOutputs.current)
      on: !!AudioOutputs.current
      toggles: false
      onOpened: root.audioOutputPanelRequested()
    }
  }

  Row {
    spacing: root.spacing

    // timer: click starts and pauses, right click changes the minutes, holding it bursts it
    SmallTile {
      id: timerBtn
      readonly property bool counting: countdownModule.running || countdownModule.remainingSeconds > 0
      on: countdownModule.running
      tint: bursting ? Theme.burstFg : on ? Theme.timerRunningFg : Theme.fg4
      icon: String.fromCodePoint(countdownModule.running ? 0xed45 : 0xef93)
      label: counting ? countdownModule.formatted() : selectedMinutes + " min"
      pressed: timerMouse.pressed
      z: 1 // the burst flies over the others
      property int selectedMinutes: Config.timerPresets[0] ?? 5
      property bool burstTriggered: false
      property bool bursting: false
      readonly property var burstPalette: Theme.burstPalette

      // hold to burst the running timer with a small explosion
      function burst() {
        if (!countdownModule.running && countdownModule.remainingSeconds <= 0) return
        burstTriggered = true
        bursting = true
        burstEndTimer.start()
        countdownModule.reset()
        burstFlashAnim.restart()
        timerRowPop.restart()
        for (var i = 0; i < burstParticles.count; ++i) burstParticles.itemAt(i).burst()
      }

      Timer {
        id: burstHoldTimer
        interval: 500
        repeat: false
        onTriggered: timerBtn.burst()
      }

      Timer {
        id: burstEndTimer
        interval: 560
        repeat: false
        onTriggered: timerBtn.bursting = false
      }

      // quick orange flash on the button face
      Rectangle {
        id: burstFlash
        anchors.fill: parent
        radius: timerBtn.radius
        color: Theme.burstFg
        visible: false
        opacity: 0
      }

      SequentialAnimation {
        id: burstFlashAnim
        running: false
        onStarted: burstFlash.visible = true
        NumberAnimation { target: burstFlash; property: "opacity"; from: 0.85; to: 0; duration: 400; easing.type: Easing.OutQuad }
        ScriptAction { script: burstFlash.visible = false }
      }

      // the timer glyph pops and vanishes
      SequentialAnimation {
        id: timerRowPop
        running: false
        ParallelAnimation {
          NumberAnimation { target: timerBtn.content; property: "scale"; to: 1.8; duration: 200; easing.type: Easing.OutQuad }
          NumberAnimation { target: timerBtn.content; property: "opacity"; to: 0; duration: 240; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: { timerBtn.content.scale = 1; timerBtn.content.opacity = 1 } }
      }

      // debris flying out from the center
      Item {
        anchors.centerIn: parent
        Repeater {
          id: burstParticles
          model: 10
          delegate: Rectangle {
            id: p
            property real tx: 0
            property real ty: 0
            width: 3 + Math.random() * 4
            height: width
            radius: width / 2
            color: timerBtn.burstPalette[index % timerBtn.burstPalette.length]
            x: -width / 2
            y: -height / 2
            visible: false
            opacity: 0
            function burst() {
              var d = 22 + Math.random() * 48
              var a = Math.random() * 2 * Math.PI
              tx = Math.cos(a) * d
              ty = Math.sin(a) * d
              visible = true
              fly.restart()
            }
            SequentialAnimation {
              id: fly
              running: false
              ParallelAnimation {
                NumberAnimation { target: p; property: "x"; from: -p.width / 2; to: p.tx; duration: 500; easing.type: Easing.OutCubic }
                NumberAnimation { target: p; property: "y"; from: -p.height / 2; to: p.ty; duration: 500; easing.type: Easing.OutCubic }
                NumberAnimation { target: p; property: "opacity"; from: 1; to: 0; duration: 500; easing.type: Easing.OutCubic }
              }
            }
          }
        }
      }

      MouseArea {
        id: timerMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onPressed: (mouse) => {
          if (mouse.button !== Qt.LeftButton) return
          timerBtn.burstTriggered = false
          if (countdownModule.running || countdownModule.remainingSeconds > 0) {
            burstHoldTimer.start()
          }
        }
        onReleased: (mouse) => {
          if (mouse.button !== Qt.LeftButton) return
          burstHoldTimer.stop()
        }
        onClicked: (mouse) => {
          if (mouse.button === Qt.LeftButton && timerBtn.burstTriggered) return
          if (mouse.button === Qt.MiddleButton) { countdownModule.reset(); return }
          if (mouse.button === Qt.RightButton) {
            if (countdownModule.running || countdownModule.remainingSeconds > 0) return
            const presets = Config.timerPresets
            const idx = presets.indexOf(timerBtn.selectedMinutes)
            timerBtn.selectedMinutes = presets[(idx + 1) % presets.length]
            return
          }
          if (countdownModule.running) { countdownModule.pause(); return }
          if (countdownModule.remainingSeconds > 0) { countdownModule.resume(); return }
          countdownModule.start(timerBtn.selectedMinutes)
        }
      }
    }

    SmallTile {
      icon: String.fromCodePoint(notificationModule.dndEnabled ? 0xece9 : 0xea35)
      label: notificationModule.dndEnabled ? "No molestar" : "Avisos"
      on: notificationModule.dndEnabled
      // click silences them, right click opens the history
      onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton) root.notificationsRequested()
        else notificationModule.dndEnabled = !notificationModule.dndEnabled
      }
    }

    SmallTile {
      icon: String.fromCodePoint(0xece7) // moon-stars
      label: "Luz cálida"
      on: nightLight.on
      onClicked: nightLight.on = !nightLight.on
    }

    // picks a color from the screen and copies it
    SmallTile {
      icon: String.fromCodePoint(0xebe6) // color-picker
      label: "Color"
      onClicked: root.colorPickRequested()
    }

    // power profile: each click goes to the next one
    SmallTile {
      readonly property int profile: PowerProfiles.profile
      icon: String.fromCodePoint(profile === PowerProfile.PowerSaver ? 0xed4f : profile === PowerProfile.Performance ? 0xec45 : 0xeab1)
      label: profile === PowerProfile.PowerSaver ? "Ahorro" : profile === PowerProfile.Performance ? "Rendimiento" : "Equilibrado"
      on: profile === PowerProfile.Performance
      onClicked: PowerProfiles.profile = profile === PowerProfile.PowerSaver ? PowerProfile.Balanced
        : profile === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance
        : PowerProfile.PowerSaver
    }
  }
}
