pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Audio outputs known to PipeWire, shared by the AudioOutput pill and its panel.
// Picking one only changes where audio plays: Bluetooth devices stay connected.
Singleton {
  id: root

  // real outputs only (no app streams), sorted by name so rows don't jump around
  // when the active output changes. name/description work without binding the node.
  readonly property var sinks: {
    const nodes = Pipewire.nodes.values
    const found = []
    for (let i = 0; i < nodes.length; i++) {
      const n = nodes[i]
      if (n && n.isSink && !n.isStream) found.push(n)
    }
    return found.sort((a, b) => a.name.localeCompare(b.name))
  }

  readonly property var current: Pipewire.defaultAudioSink
  readonly property string currentName: current ? current.name : ""

  function select(node) {
    if (node) Pipewire.preferredDefaultAudioSink = node
  }

  function kindOf(node) {
    const name = node ? node.name : ""
    if (name.startsWith("bluez_output.")) return "bluetooth"
    if (/hdmi|displayport/i.test(name)) return "hdmi"
    if (/analog/i.test(name)) return "analog"
    return "other"
  }

  // short name for the pill and the first line of a row
  function labelOf(node) {
    if (!node) return "No output"
    switch (kindOf(node)) {
      case "analog": return "Speakers" // "Starship/Matisse HD Audio..." is too long for the pill
      case "hdmi": return "HDMI"
      default: return node.description || node.nickname || node.name
    }
  }

  // second line of a row: says which hardware the short name refers to
  function detailOf(node) {
    if (!node) return ""
    if (kindOf(node) === "bluetooth") return "Bluetooth"
    return node.description || node.nickname || node.name
  }

  function iconOf(node) {
    switch (kindOf(node)) {
      case "bluetooth": return String.fromCodePoint(0xf02cb) // nf-md-headphones
      case "hdmi": return String.fromCodePoint(0xf0379)      // nf-md-monitor
      case "analog": return String.fromCodePoint(0xf04c3)    // nf-md-speaker
      default: return String.fromCodePoint(0xf057e)          // nf-md-volume_high
    }
  }
}
