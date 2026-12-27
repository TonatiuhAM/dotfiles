import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// What changes in the system and is worth a word: Bluetooth, microphone, warm light, power
// profile, do not disturb. It only tells; shell.qml shows it in the pill's drop (OsdDrop.qml).
// It also knows whether the screen is being shared, which MicDrop.qml keeps in sight.
Scope {
  id: root

  property bool warm: false // the night light
  property bool dnd: false
  property bool recording: false // some app is using the microphone

  // icon is a Tabler code point; on = lit, off = dimmed
  signal notice(int icon, string text, bool on)
  signal micLevel()

  // everything "changes" while the shell learns the initial state
  property bool ready: false
  Timer { interval: 4000; running: true; onTriggered: root.ready = true }
  function tell(icon, text, on) { if (ready) notice(icon, text, on) }

  onWarmChanged: tell(warm ? 0xece7 : 0xeb30, warm ? "Luz cálida activada" : "Luz cálida desactivada", warm)
  onDndChanged: tell(dnd ? 0xece9 : 0xea35, dnd ? "No molestar activado" : "No molestar desactivado", !dnd)

  readonly property int profile: PowerProfiles.profile
  onProfileChanged: {
    if (profile === PowerProfile.PowerSaver) tell(0xed4f, "Ahorro de energía", true)
    else if (profile === PowerProfile.Performance) tell(0xec45, "Máximo rendimiento", true)
    else tell(0xeab1, "Energía equilibrada", true)
  }

  // --- Bluetooth ---
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool bluetoothOn: adapter !== null && adapter.enabled
  onBluetoothOnChanged: {
    tell(bluetoothOn ? 0xea37 : 0xeceb, bluetoothOn ? "Bluetooth activado" : "Bluetooth desactivado", bluetoothOn)
    toggled.restart()
  }
  // turning it off drops every device: one notice is enough
  Timer { id: toggled; interval: 1500 }

  Instantiator {
    model: Bluetooth.devices
    delegate: QtObject {
      id: device
      required property var modelData
      readonly property bool connected: modelData.connected
      readonly property string name: modelData.name || modelData.deviceName || "Dispositivo"
      onConnectedChanged: {
        if (!connected && (toggled.running || !root.bluetoothOn)) return
        const short = name.length > 20 ? name.slice(0, 19) + "…" : name
        root.tell(connected ? 0xecea : 0xeceb, short + (connected ? " conectado" : " desconectado"), connected)
      }
    }
  }

  // --- microphone level ---
  readonly property var mic: Pipewire.defaultAudioSource
  readonly property bool micReady: mic !== null && mic.ready && mic.audio !== null
  readonly property bool micMuted: micReady && mic.audio.muted
  readonly property real micVolume: micReady ? mic.audio.volume : 0
  PwObjectTracker { objects: root.mic ? [root.mic] : [] }

  // another microphone brings its own level: that isn't a change
  property bool micSettled: false
  onMicReadyChanged: { micSettled = false; settle.restart() }
  onMicChanged: { micSettled = false; settle.restart() }
  Timer { id: settle; interval: 800; onTriggered: root.micSettled = true }

  onMicMutedChanged: if (ready && micSettled) micLevel()
  // apps in a call adjust the level all the time by themselves
  onMicVolumeChanged: if (ready && micSettled && !recording) micLevel()

  // --- screen sharing ---
  // Hyprland says so for every capture, a plain screenshot too: only what lasts counts
  property int captures: 0
  property bool sharing: false
  onCapturesChanged: {
    if (captures > 0) { stopTimer.stop(); if (!sharing && !startTimer.running) startTimer.start() }
    else { startTimer.stop(); if (sharing) stopTimer.restart() }
  }
  Timer { id: startTimer; interval: 1200; onTriggered: root.sharing = true }
  Timer { id: stopTimer; interval: 400; onTriggered: root.sharing = false }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "screencast") root.captures = Math.max(0, root.captures + (event.data.startsWith("1") ? 1 : -1))
    }
  }
}
