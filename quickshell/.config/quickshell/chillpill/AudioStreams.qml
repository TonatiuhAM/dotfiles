import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// The default microphone and the apps that are playing something. An app can have several
// streams (one per browser tab): they are one row and move together.
Scope {
  id: root

  readonly property var mic: Pipewire.defaultAudioSource
  readonly property bool micReady: !!mic && mic.ready && !!mic.audio

  readonly property var streams: Pipewire.nodes.values.filter(n => n && n.type === PwNodeType.AudioOutStream)
  // volume and properties only exist for tracked nodes
  PwObjectTracker { objects: root.streams.concat(root.mic ? [root.mic] : []) }

  // [{ key, name, icon, nodes }], by name so that rows don't jump around
  readonly property var apps: {
    const map = new Map()
    for (const n of streams) {
      if (!n.ready || !n.audio) continue
      const p = n.properties
      const binary = p["application.process.binary"] || ""
      if (/^pw-(play|cat)$/.test(binary) || /^pw-(play|cat)$/.test(p["application.name"] || n.name)) continue // notification sounds
      const name = p["application.name"] || binary || n.description || n.name
      const key = name.toLowerCase()
      if (!map.has(key)) map.set(key, { key: key, name: nameOf(name, binary), icon: iconOf(p, name, binary), nodes: [] })
      map.get(key).nodes.push(n)
    }
    return Array.from(map.values()).sort((a, b) => a.name.localeCompare(b.name))
  }

  function entryOf(name, binary) {
    return DesktopEntries.heuristicLookup(name) || (binary ? DesktopEntries.heuristicLookup(binary) : null)
  }
  function nameOf(name, binary): string {
    const de = entryOf(name, binary)
    const found = de && de.name ? de.name : name
    return found.charAt(0).toUpperCase() + found.slice(1)
  }
  function iconOf(props, name, binary): string {
    const de = entryOf(name, binary)
    for (const icon of [de ? de.icon : "", props["application.icon-name"], binary]) {
      if (!icon) continue
      const path = icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true)
      if (path) return path
    }
    return ""
  }

  function setVolume(nodes, percent): void {
    for (const n of nodes) if (n && n.ready && n.audio) n.audio.volume = percent / 100
  }
  function toggleMute(nodes): void {
    const mute = !nodes.every(n => n.audio && n.audio.muted)
    for (const n of nodes) if (n && n.ready && n.audio) n.audio.muted = mute
  }
}
