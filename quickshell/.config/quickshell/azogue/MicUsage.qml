import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Whether some app is recording from a microphone right now.
Scope {
  id: root

  // a capture stream fed by a real input. Streams fed by an output (the visualizer's cava,
  // screen recorders) are linked to a sink's monitor, so they don't count
  readonly property var micLinks: Pipewire.linkGroups.values.filter(g =>
    g && g.source && g.target
      && g.target.type === PwNodeType.AudioInStream
      && (g.source.type === PwNodeType.AudioSource || g.source.type === PwNodeType.AudioDuplex))

  // apps can keep the link open while paused: only a running one is recording
  readonly property bool recording: micLinks.some(g => g.state === PwLinkState.Active)

  // `recording` without the short gaps apps leave when they reopen the stream
  property bool active: false
  onRecordingChanged: {
    if (recording) { offTimer.stop(); active = true }
    else offTimer.restart()
  }

  Timer {
    id: offTimer
    interval: 250
    onTriggered: root.active = false
  }

  PwObjectTracker { objects: root.micLinks }
}
