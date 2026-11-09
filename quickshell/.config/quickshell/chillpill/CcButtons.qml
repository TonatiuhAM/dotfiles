import QtQuick
import QtQuick.Layouts
import PillBackend

RowLayout {
  id: root

  readonly property real dpi: Config.dpiScale

  property real buttonWidth
  property real buttonHeight
  property real buttonRadius
  property color buttonBgOff
  property color buttonFgOff

  property bool notificationPopup: false
  property bool controlCenterOpen: false
  property bool mediaAutoOpened: false
  property bool hasPlayer: false
  property real playerHeight: 0

  // the wifi panel lives in the cc box (see shell.qml), so just ask for a toggle
  signal wifiPanelToggleRequested()

  // the bluetooth panel lives in the cc box (see shell.qml), so just ask for a toggle
  signal bluetoothPanelToggleRequested()

  // same for the audio output panel
  signal audioOutputPanelToggleRequested()

  anchors.top: parent.top
  anchors.topMargin: hasPlayer ? playerHeight + 93 : 5
  anchors.left: parent.left
  anchors.right: parent.right
  anchors.leftMargin: 3 * dpi
  anchors.rightMargin: 5 * dpi

  // wifi
  Rectangle {
    implicitWidth: root.buttonWidth
    implicitHeight: root.buttonHeight
    radius: root.buttonRadius
    visible: root.controlCenterOpen && !root.mediaAutoOpened
    color: WifiController.enabled
            ? (wifiHover.hovered ? Theme.chipHover(Theme.ccActiveBg) : Theme.ccActiveBg)
            : (wifiHover.hovered ? Theme.chipHover(root.buttonBgOff) : root.buttonBgOff)
    scale: wifiMouse.pressed ? 0.93 : 1.0
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

    MarqueeText {
        anchors.centerIn: parent
        spacing: 5 * root.dpi
        icon: "\uf1eb"
        iconColor: WifiController.enabled ? Theme.ccActiveFg : root.buttonFgOff
        iconFontFamily: Theme.nerdFontFamily
        iconPixelSize: 12

        text: !WifiController.enabled ? "Off"
            : WifiController.currentSsid.length > 0 ? WifiController.currentSsid
            : (WifiController.statusText.length > 0 ? WifiController.statusText : "Not connected")
        color: WifiController.enabled ? Theme.fg : root.buttonFgOff
        font { family: Theme.fontFamily; pixelSize: 10; weight: 500 }
        maxWidth: 50
    }

    HoverHandler { id: wifiHover }
    MouseArea {
      id: wifiMouse
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton) {
          root.wifiPanelToggleRequested()   // WifiPanel rescans on open
          return
        }
        WifiController.setEnabled(!WifiController.enabled)
      }
    }
  }

  // silent notifications
  Rectangle {
    id: dndBtn
    implicitWidth: root.buttonWidth
    implicitHeight: root.buttonHeight
    radius: root.buttonRadius
    visible: root.controlCenterOpen && !root.mediaAutoOpened
    color: notificationModule.dndEnabled
    ? (dndHover.hovered ? Theme.chipHover(Theme.ccDndBg) : Theme.ccDndBg)
    : (dndHover.hovered ? Theme.chipHover(root.buttonBgOff) : root.buttonBgOff)
    scale: dndMouse.pressed ? 0.93 : 1.0
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

    Text {
      text: String.fromCodePoint(0xf1f6)
      color: notificationModule.dndEnabled ? Theme.ccDndFg : root.buttonFgOff
      anchors.centerIn: parent
      font { family: Theme.nerdFontFamily; pixelSize: 13 }
    }
    HoverHandler { id: dndHover }
    MouseArea {
      id: dndMouse
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: notificationModule.dndEnabled = !notificationModule.dndEnabled
    }
  }

  // audio output: shows what's playing audio now, click opens the list to switch it
  Rectangle {
    id: audioBtn
    implicitWidth: root.buttonWidth
    implicitHeight: root.buttonHeight
    radius: root.buttonRadius
    visible: root.controlCenterOpen && !root.mediaAutoOpened
    color: AudioOutputs.current
            ? (audioHover.hovered ? Theme.chipHover(Theme.ccActiveBg) : Theme.ccActiveBg)
            : (audioHover.hovered ? Theme.chipHover(root.buttonBgOff) : root.buttonBgOff)
    scale: audioMouse.pressed ? 0.93 : 1.0
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
    RowLayout {
      anchors.centerIn: parent
      spacing: 5 * root.dpi
      Text {
        text: AudioOutputs.iconOf(AudioOutputs.current)
        color: AudioOutputs.current ? Theme.ccActiveFg : root.buttonFgOff
        font { family: Theme.nerdFontFamily; pixelSize: 15 }
      }
      MarqueeText {
        text: AudioOutputs.labelOf(AudioOutputs.current)
        color: AudioOutputs.current ? Theme.fg : root.buttonFgOff
        font { family: Theme.fontFamily; pixelSize: 10; weight: 400 }
        maxWidth: 50
      }
    }
    HoverHandler { id: audioHover }
    MouseArea {
      id: audioMouse
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.audioOutputPanelToggleRequested()
    }
  }

  // bluetooth
  Rectangle {
    id: btBtn
    implicitWidth: root.buttonWidth
    implicitHeight: root.buttonHeight
    radius: root.buttonRadius
    visible: root.controlCenterOpen && !root.mediaAutoOpened
    color: BluetoothController.enabled
            ? (btHover.hovered ? Theme.chipHover(Theme.ccActiveBg) : Theme.ccActiveBg)
            : (btHover.hovered ? Theme.chipHover(root.buttonBgOff) : root.buttonBgOff)
    scale: btMouse.pressed ? 0.93 : 1.0
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
    RowLayout {
      anchors.centerIn: parent
      spacing: 5 * root.dpi
      Text {
        text: "\uf294"
        color: BluetoothController.enabled ? Theme.ccActiveFg : root.buttonFgOff
        font { family: Theme.nerdFontFamily; pixelSize: 15 }
      }
      MarqueeText {
        text: !BluetoothController.enabled ? "Off"
            : BluetoothController.currentDeviceName.length > 0 ? BluetoothController.currentDeviceName
            : (BluetoothController.statusText.length > 0 ? BluetoothController.statusText : "Not connected")
        color: BluetoothController.enabled ? Theme.fg : root.buttonFgOff
        font { family: Theme.fontFamily; pixelSize: 10; weight: 400 }
        maxWidth: 50
      }
    }
    HoverHandler { id: btHover }
    MouseArea {
      id: btMouse
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton) {
          root.bluetoothPanelToggleRequested()
          return
        }
        BluetoothController.setEnabled(!BluetoothController.enabled)
      }
    }
  }
}
