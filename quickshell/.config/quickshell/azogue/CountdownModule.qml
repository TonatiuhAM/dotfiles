import Quickshell
import Quickshell.Io
import QtQuick

// The countdown. It counts against the time it ends at, and that is kept on disk: restarting or
// reloading the shell doesn't lose it, it goes on as if nothing had happened.
Item {
  id: root

  signal timerFinished

  property int totalSeconds: 0
  property int remainingSeconds: 0
  property bool running: false
  property double endsAt: 0 // ms since epoch, while it runs

  // ended while the shell was closed: still worth ringing if it wasn't longer ago than this
  readonly property int lateAlarm: 10 * 60 * 1000

  function start(minutes) {
    totalSeconds = minutes * 60
    remainingSeconds = totalSeconds
    run()
  }

  function run() {
    endsAt = Date.now() + remainingSeconds * 1000
    running = true
    save()
  }

  function pause() { tick(); if (running) { running = false; save() } }
  function resume() { if (remainingSeconds > 0) run() }
  function reset() { running = false; totalSeconds = 0; remainingSeconds = 0; save() }

  function tick() {
    if (!running) return
    remainingSeconds = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000))
    if (remainingSeconds > 0) return
    running = false
    save()
    timerFinished()
  }

  function formatted() {
    let m = Math.floor(remainingSeconds / 60)
    let s = remainingSeconds % 60
    return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
  }

  // only when something changes, not every second
  function save() {
    file.setText(JSON.stringify({ total: totalSeconds, remaining: remainingSeconds, running: running, endsAt: endsAt }))
  }

  function restore(text) {
    let saved = null
    try { saved = JSON.parse(text) } catch (e) {}
    if (!saved || !(saved.remaining > 0) || totalSeconds > 0) return
    const late = Date.now() - saved.endsAt
    if (saved.running && late > lateAlarm) { save(); return } // from long ago: forget it
    totalSeconds = saved.total
    remainingSeconds = saved.remaining
    if (!saved.running) return
    endsAt = saved.endsAt
    running = true
    tick()
  }

  FileView {
    id: file
    property bool primed: false
    path: Quickshell.env("HOME") + "/.local/state/azogue/countdown.json"
    printErrors: false // there is none the first time
    blockWrites: true // the shell may be killed right after
    onLoaded: {
      if (primed) return
      primed = true
      root.restore(text())
    }
  }

  Timer {
    interval: 250 // finer than a second, so that none is skipped
    repeat: true
    running: root.running
    onTriggered: root.tick()
  }
}
