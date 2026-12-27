import Quickshell
import QtQuick
import Quickshell.Io

Item {
  id: root

  // toast state
  property var queue: []
  property var current: null
  readonly property bool active: current !== null
  property int displayTime: Config.notificationDisplayTime

  property int _idCounter: 0
  property bool dndEnabled: false
  // while Noctalia owns the notifications, the button silences them there
  onDndEnabledChanged: {
    if (!Config.notificationServer)
      Quickshell.execDetached(["noctalia", "msg", "notification-dnd-set", dndEnabled ? "on" : "off"])
  }
  property var notifications: []
  property var notificationsReversed: [] // pre-computed. avoid recomputing per bindig
  property int maxStored: Config.maxNotificationsInStack
  property bool avoidDuplicateNotifications: Config.avoidDuplicateNotifications

  // Played by a separate process on purpose. QtMultimedia's SoundEffect keeps its own
  // PipeWire connection in a background thread for the shell's whole lifetime, and that
  // thread segfaulted the shell when a Bluetooth output went away.
  Process {
    id: notifySound
    command: ["pw-play", Quickshell.shellDir + "/share/notification.wav"]
  }

  // Apps that already play their own notification sound; ours would overlap with it.
  // Web apps (Vivaldi/Chromium PWAs) report the browser as appName, but the body carries
  // the site origin ("web.whatsapp.com"), and some builds expose the PWA's app id.
  readonly property var silentApps: [
    "whatsapp", "zapzap", "wasistlos", "whatsie",
    "hnpfjngllnobngcgfapefoaidbinmjnm" // WhatsApp Web PWA id in Vivaldi
  ]

  function playsOwnSound(notif): bool {
    const id = [notif.appName, notif.desktopEntry, notif.appIcon, notif.image]
      .join(" ").toLowerCase()
    if (silentApps.some(app => id.includes(app))) return true
    // Only the origin, so a message that merely mentions "WhatsApp" still plays a sound
    return (notif.body || "").toLowerCase().includes("web.whatsapp.com")
  }

  function trigger(notif): void {
    if (notif && playsOwnSound(notif)) return
    notifySound.running = true // no-op while a sound is already playing
  }

  function syncReversed(): void {
    notificationsReversed = notifications.slice().reverse()
  }

  function makeEntry(notif) {
    const entry = {}
    for (let key in notif) {
      entry[key] = notif[key]
    }
    entry.notif = notif
    entry.baseSummary = notif.summary
    entry.count = 1
    entry.receivedTime = new Date()
    entry.tracked = true
    entry._id = _idCounter++
    return entry
  }

  function findDuplicate(notif) {
    for (let i = 0; i < notifications.length; i++) {
      const e = notifications[i]
      if (e.appName === notif.appName &&
          e.baseSummary === notif.summary &&
          e.body === notif.body) {
        return e
      }
    }
    return null
  }

  function enqueue(notif): void {
      // conditional duplicate check
      if (avoidDuplicateNotifications) {
        const dup = findDuplicate(notif)
        if (dup) {
          dup.notif = notif // keep the newest one so its actions are still alive
          dup.count += 1
          dup.summary = dup.baseSummary + " (" + dup.count + ")"
          dup.receivedTime = new Date()

          const idx = notifications.indexOf(dup)
          if (idx !== -1) notifications.splice(idx, 1)
          notifications.push(dup)

          syncReversed()
          notificationsChanged()
          if (!dndEnabled) {
            queue.push(dup)
            trigger(dup)
            if (!current) advance()
          }
          console.log("Duplicate notification incremented:", dup.summary)
          return
        }
      }

    const entry = makeEntry(notif)
    notifications.push(entry)
    if (notifications.length > maxStored) {
      const old = notifications.shift()
      old.tracked = false
    }
    syncReversed()
    notificationsChanged()
    if (dndEnabled) return
    queue.push(entry)
    trigger(entry)
    if (!current) advance()
  }

  function advance(): void {
    if (queue.length === 0) { current = null; return }
    current = queue.shift()
    hideTimer.restart()
  }

  function findEntry(target) {
    for (let i = 0; i < notifications.length; i++) {
      const e = notifications[i]
      if (e === target || e.notif === target || e._id === target)
        return i
    }
    return -1
  }

  function dismiss(target): void {
    const idx = findEntry(target)
    if (idx === -1) return
    const entry = notifications[idx]
    notifications.splice(idx, 1)
    entry.tracked = false
    const qidx = queue.indexOf(entry)
    if (qidx !== -1) queue.splice(qidx, 1)
    syncReversed()
    notificationsChanged()
  }

  // Click on a notification: run its "default" action (or the first one the app offered).
  // Without actions, fall back to launching/focusing the sending app via its desktop entry.
  function activate(target): void {
    const idx = findEntry(target)
    const entry = idx !== -1 ? notifications[idx] : target
    if (!entry) return

    const n = entry.notif // null if the app already closed the notification
    let action = null
    if (n && n.actions) {
      for (let i = 0; i < n.actions.length; i++) {
        const a = n.actions[i]
        if (a.identifier === "default") { action = a; break }
        if (!action) action = a
      }
    }

    if (action) {
      action.invoke()
    } else {
      const de = DesktopEntries.heuristicLookup(entry.desktopEntry || entry.appName || "")
      if (de) de.execute()
    }

    if (current === entry) { hideTimer.stop(); advance() }
    dismiss(entry)
  }

  function clearAll(): void {
    for (let i = 0; i < notifications.length; i++) notifications[i].tracked = false
    notifications = []
    notificationsReversed = []
    notificationsChanged()
  }

  Timer {
    id: hideTimer
    interval: root.displayTime
    onTriggered: root.advance()
  }
}
