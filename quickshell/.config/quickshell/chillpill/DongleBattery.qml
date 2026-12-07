import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Battery of 2.4G dongle devices (Lofree keyboard, VXE mouse...) read from the
// Compx receivers over hidraw by scripts/dongle-battery.py.
// Devices that are asleep keep showing their last reading, dimmed.
RowLayout {
  id: root
  spacing: 8 * Config.pillScale

  property int fontSize: 10 * Config.pillScale
  property int pollSeconds: 30

  // [{ id, name, kind, percent, charging, online, stale, updated }]
  property var devices: []

  function colorFor(d) {
    if (d.charging || d.percent === null || d.percent > 30) return Theme.ok
    return d.percent <= 15 ? Theme.danger : Theme.warnMed
  }

  function iconFor(d) {
    if (d.kind === "keyboard") return "󰌌"
    if (d.kind === "mouse") return "󰍽"
    return "󰂯"
  }

  // used by TooltipPopup.qml
  function tooltipText() {
    if (devices.length === 0) return "No dongle devices"
    return devices.map(function(d) {
      let s = d.name + ": " + (d.percent === null ? "--" : d.percent + "%")
      if (d.charging) s += " • Charging"
      else if (!d.online) s += " • Asleep"
      if (d.stale && d.updated) {
        const mins = Math.round((Date.now() / 1000 - d.updated) / 60)
        s += " (" + (mins < 1 ? "just now" : mins < 60 ? mins + "m ago"
                                : Math.round(mins / 60) + "h ago") + ")"
      }
      return s
    }).join("\n")
  }

  // long-running reader: prints a JSON array every pollSeconds
  Process {
    id: reader
    running: true
    command: ["python3", "-I", Quickshell.shellDir + "/scripts/dongle-battery.py", String(root.pollSeconds)]
    stdout: SplitParser {
      onRead: data => {
        try { root.devices = JSON.parse(data) }
        catch (e) { console.warn("dongle-battery: bad line", data) }
      }
    }
    // restart if the script dies (e.g. receiver unplugged mid-write)
    onExited: restartTimer.restart()
  }

  Timer {
    id: restartTimer
    interval: 5000
    onTriggered: reader.running = true
  }

  Repeater {
    model: root.devices
    delegate: RowLayout {
      required property var modelData
      spacing: 3 * Config.pillScale
      // asleep devices show their cached value, dimmed
      opacity: modelData.online ? 1 : 0.5

      Text {
        text: root.iconFor(modelData)
        color: root.colorFor(modelData)
        font { family: Theme.nerdFontFamily; pixelSize: root.fontSize + 2 }
      }

      Text {
        text: modelData.charging && modelData.percent === null ? "󱐋"
              : modelData.percent === null ? "--"
              : modelData.percent + "%" + (modelData.charging ? "󱐋" : "")
        color: Theme.fg
        font {
          family: modelData.charging ? Theme.nerdFontFamily : Theme.fontFamily
          weight: 500
          pixelSize: root.fontSize
        }
      }
    }
  }
}
