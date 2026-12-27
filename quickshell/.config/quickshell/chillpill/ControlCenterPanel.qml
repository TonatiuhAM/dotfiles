import Quickshell
import Quickshell.Io
import QtQuick

// contents of the control center, the general menu, instantiated by shell.qml: a stack of
// blocks with the user, date and weather, buttons, computer and batteries, volume and tray.
// Music and notifications have their own places (MediaPanel.qml, NotificationHistoryPanel.qml)
Item {
  id: root

  // height it needs; the pill takes it from here
  readonly property real wantedHeight: contents.implicitHeight + 8

  Process { id: brightnessSetProc; running: false }

  Column {
    id: contents
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
    spacing: 8

    CcInfo {
      id: info
      width: parent.width
      active: box.controlCenter
      // its two pieces go in different places of the stack
      header.parent: headerSlot
      stats.parent: statsSlot
      visible: false
      onPowerRequested: { box.controlCenter = false; box.powerMenu = true }
      onDateClicked: box.toggleCalendar()
      onWeatherClicked: box.toggleWeather()
    }

    Item { id: headerSlot; width: parent.width; height: info.header.height }

    CcButtons {
      width: parent.width
      onWifiPanelRequested: box.wifiPanelOpen = true
      onBluetoothPanelRequested: box.bluetoothPanelOpen = true
      onAudioOutputPanelRequested: box.audioOutputPanelOpen = true
      onNotificationsRequested: box.notificationsOpen = true
    }

    Item { id: statsSlot; width: parent.width; height: info.stats.height }

    Rectangle {
      width: parent.width
      height: sliders.implicitHeight + 24
      radius: 16
      color: Theme.bg2

      CcSliders {
        id: sliders
        anchors { left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 6; verticalCenter: parent.verticalCenter }
        sliderHeight: box.sliderHeight
        sliderRadius: box.sliderRadius
        sliderColor: box.sliderColor
        sliderHitSlop: box.sliderHitSlop
        volIcon: box.volumeModule ? box.volumeModule.icon : ""
        volMuted: box.volumeModule ? box.volumeModule.muted : false
        volPercent: box.volumeModule ? box.volumeModule.intendedVol : 0
        volMax: Config.maxVolume
        hasBrightness: brightnessModule.backlightDevice !== ""
        brightnessIcon: brightnessModule.icon
        brightnessPercent: brightnessModule.percent

        onVolumeChangeRequested: (fraction) => {
          if (box.volumeModule)
            box.volumeModule.setVolume(Math.round(Math.max(0, Math.min(1, fraction)) * Config.maxVolume))
        }
        onBrightnessChangeRequested: (fraction) => {
          let pct = Math.round(Math.max(0, Math.min(1, fraction)) * 100)
          brightnessSetProc.command = ["brightnessctl", "set", pct + "%"]
          brightnessSetProc.running = false
          brightnessSetProc.running = true
        }
      }
    }

    CcTray {
      width: parent.width
      hostWindow: panelWindow
    }
  }
}
