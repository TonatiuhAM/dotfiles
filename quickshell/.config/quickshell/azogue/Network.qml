import Quickshell
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

RowLayout {
  id: root

  spacing: 4 * Config.paddingScale

  property string iconFg: Theme.netFg
  property string disconIconFg: Theme.netFgOff

  readonly property bool wifiEnabled: Networking.wifiEnabled
  property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
  property var active: wifiDevice ? wifiDevice.networks.values.find(n => n.connected) : null

  property var tetherDevice: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected)
  readonly property bool tethered: tetherDevice !== undefined
  // usb tethering shows up as usb0 or a usb-path name (enp0s20f0u1), anything else wired is plain ethernet
  readonly property bool usbTether: tethered && /^usb|u\d+(i\d+)?$/.test(tetherDevice.name || "")

  readonly property real signal: active ? active.signalStrength * 100 : 0

  // the OSD drop takes the icon away while it's out (see OsdDrop.qml); the slot stays empty
  property bool lent: false
  readonly property alias iconItem: iconText

  // drawn with Theme.iconFontFamily
  readonly property string icon: {
    if (root.usbTether) return String.fromCodePoint(0xf00c) // usb
    if (root.tethered) return String.fromCodePoint(0xeccc) // ethernet
    if (!Networking.wifiEnabled) return String.fromCodePoint(0xecfa) // wifi-off
    if (!active) return String.fromCodePoint(0xebfe) // wifi-question
    const s = signal / 100
    return String.fromCodePoint(s >= 0.75 ? 0xeb52 : s >= 0.50 ? 0xeba5 : s >= 0.25 ? 0xeba4 : 0xeba3) // wifi, wifi-2..0
  }

  function toggleWifi() {
    Networking.wifiEnabled = !Networking.wifiEnabled
  }

  // only the icon: the name and signal are in the tooltip
  Text {
    id: iconText
    opacity: root.lent ? 0 : 1
    text: root.icon
    color: root.tethered || root.wifiEnabled ? root.iconFg : root.disconIconFg

    font {
      family: Theme.iconFontFamily
      pixelSize: 14 * Config.pillScale
    }
  }
}
