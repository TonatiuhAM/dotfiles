import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Services.Notifications

Item {
  id: root

  // toasts on screen, newest first: { eid, leaving }. NotificationDrops.qml draws them and
  // calls gone() once the bar has absorbed one
  readonly property ListModel toasts: ListModel {}
  readonly property int maxToasts: 3
  readonly property bool active: toasts.count > 0
  property var current: null // the newest one, for the card over fullscreen windows
  signal refreshed(int eid)  // its app changed it, or it arrived again

  property int _idCounter: 0
  readonly property alias history: store
  property alias dndEnabled: store.dnd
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
    // same sound and volume as Noctalia, from the system's theme (sound-theme-freedesktop)
    command: ["pw-play", "--volume=0.5", "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"]
  }

  // Apps that already play their own notification sound; ours would overlap with it.
  // Web apps (Vivaldi/Chromium PWAs) report the browser as appName, but they bring
  // the site origin ("web.whatsapp.com"), and some builds expose the PWA's app id.
  readonly property var silentApps: [
    "whatsapp", "zapzap", "wasistlos", "whatsie",
    "hnpfjngllnobngcgfapefoaidbinmjnm" // WhatsApp Web PWA id in Vivaldi
  ]

  function playsOwnSound(entry): bool {
    const id = [entry.appName, entry.desktopEntry, entry.appIcon, entry.image, entry.origin]
      .join(" ").toLowerCase()
    return silentApps.some(app => id.includes(app))
  }

  function trigger(entry): void {
    if (entry.own || playsOwnSound(entry)) return
    notifySound.running = true // no-op while a sound is already playing
  }

  function syncReversed(): void {
    notificationsReversed = notifications.slice().reverse()
  }

  // Web notifications start with a link to the site: it goes apart, or it would be the only
  // line that fits. Remote images are dropped too
  function splitBody(notif) {
    let body = (notif.body || "").replace(/<img[^>]*>/gi, "")
    let origin = ""
    const link = body.match(/^\s*<a href="https?:\/\/([^"\/]+)[^"]*">[^<]*<\/a>\s*/i)
    const line = /vivaldi|chrom|brave|edge|opera/i.test(notif.appName)
      ? body.match(/^\s*([a-z0-9-]+(?:\.[a-z0-9-]+)+)\s*\n+/i) : null
    const found = link || line
    if (found) { origin = found[1]; body = body.slice(found[0].length) }
    return { origin: origin, body: body.trim() }
  }

  function fill(entry, notif): void {
    const parts = splitBody(notif)
    entry.notif = notif
    entry.appName = notif.appName
    entry.appIcon = notif.appIcon
    entry.desktopEntry = notif.desktopEntry
    entry.image = notif.image
    entry.baseSummary = notif.summary
    entry.summary = notif.summary + (entry.count > 1 ? " (" + entry.count + ")" : "")
    entry.body = parts.body
    entry.origin = parts.origin
    entry.critical = notif.urgency === NotificationUrgency.Critical
    const value = notif.hints ? notif.hints["value"] : undefined
    entry.progress = value === undefined ? -1 : Math.max(0, Math.min(1, value / 100))
    entry.receivedTime = new Date()
  }

  // the app may update it (progress, more messages) or close it
  function follow(entry, notif): void {
    const update = () => {
      if (entry.notif !== notif) return
      fill(entry, notif)
      notificationsChanged()
      record(entry)
      refreshed(entry._id)
    }
    notif.summaryChanged.connect(update)
    notif.bodyChanged.connect(update)
    notif.hintsChanged.connect(update)
    notif.closed.connect(() => {
      if (entry.notif !== notif) return
      entry.notif = null
      leave(entry._id)
    })
  }

  function makeEntry(notif) {
    const entry = { count: 1, _id: _idCounter++ }
    entry.hid = Date.now().toString(36) + "-" + entry._id // unique across restarts
    entry.temporary = notif.transient // the app asks not to keep it
    fill(entry, notif)
    follow(entry, notif)
    return entry
  }

  function findDuplicate(notif) {
    for (let i = 0; i < notifications.length; i++) {
      const e = notifications[i]
      if (e.appName === notif.appName &&
          e.baseSummary === notif.summary &&
          e.body === splitBody(notif).body) {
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
          dup.count += 1
          const old = dup.notif
          fill(dup, notif) // keep the newest one so its actions are still alive
          follow(dup, notif)
          if (old) old.dismiss()

          const idx = notifications.indexOf(dup)
          if (idx !== -1) notifications.splice(idx, 1)
          notifications.push(dup)

          syncReversed()
          notificationsChanged()
          record(dup)
          if (!silenced(dup)) show(dup)
          console.log("Duplicate notification incremented:", dup.summary)
          return
        }
      }

    const entry = makeEntry(notif)
    notifications.push(entry)
    if (notifications.length > maxStored) {
      close(notifications.shift())
    }
    syncReversed()
    notificationsChanged()
    record(entry)
    if (!silenced(entry)) show(entry)
  }

  // The shell's own news (a screenshot, a color), as a toast like the others but without sound
  // or history. what: { own, summary, body, preview + previewSize or swatch, actions, open }.
  // `own` is its kind: a new one takes the place of the last
  property rect previewRect // where the picture was when it was clicked, in its window
  function announce(what): void {
    for (const old of notifications.filter(e => e.own === what.own)) dismiss(old)
    const entry = Object.assign({
      count: 1, _id: _idCounter++, temporary: true, appName: "ChillPill", appIcon: "", desktopEntry: "",
      image: "", origin: "", critical: false, progress: -1, baseSummary: what.summary, receivedTime: new Date()
    }, what)
    entry.hid = "own-" + entry._id
    entry.notif = { actions: what.actions || [], dismiss: () => {} }
    notifications.push(entry)
    syncReversed()
    notificationsChanged()
    show(entry)
  }

  function record(entry): void { if (!entry.temporary) store.record(entry) }

  // critical ones (battery...) go through "do not disturb", not through a muted app
  function silenced(entry): bool {
    return (dndEnabled && !entry.critical) || store.muted.includes(store.keyOf(entry))
  }

  // deletes them from the history, and the ones still on screen
  function forget(hids): void {
    for (const entry of notifications.filter(e => hids.includes(e.hid))) dismiss(entry)
    store.remove(hids)
  }

  // the app may still have it open; otherwise its window or web is all there is
  function openFromHistory(item): void {
    const entry = notifications.find(e => e.hid === item.id)
    if (entry) activate(entry)
    else opener.open(item)
  }

  // --- how they are shown, here and in the history ---
  function iconSource(image, app): string {
    const icon = image || app || ""
    // as a file, not as an icon: a missing icon is drawn as purple squares instead of failing
    const path = store.pathOf(icon)
    if (path.startsWith("/")) return "file://" + path
    if (/^(file|image):/.test(icon)) return icon
    return icon ? Quickshell.iconPath(icon, true) : ""
  }

  // when a notification has no picture of its own: the icon of its app
  function appIconSource(item): string {
    const own = iconSource("", item.appIcon)
    if (own) return own
    for (const name of [item.name, item.desktopEntry, item.appName]) {
      const de = !name ? null : DesktopEntries.heuristicLookup(name)
        // a web app: "WhatsApp" is installed as "WhatsApp Web"
        || DesktopEntries.applications.values.find(d => d.name.toLowerCase().startsWith(name.toLowerCase() + " "))
      if (de && de.icon) return iconSource("", de.icon)
    }
    return ""
  }

  function bodyText(body, oneLine): string {
    return (body || "").replace(/\[([^\]]+)\]\(["']?([^)"']+)["']?\)/g, '<a href="$2">$1</a>')
      .replace(/\s*\n\s*/g, oneLine ? " " : "<br>")
  }

  function show(entry): void {
    trigger(entry)
    current = entry
    for (let i = 0; i < toasts.count; i++) {
      if (toasts.get(i).eid === entry._id && !toasts.get(i).leaving) {
        refreshed(entry._id)
        return
      }
    }
    toasts.insert(0, { eid: entry._id, leaving: false })
    let staying = 0
    for (let i = 0; i < toasts.count; i++)
      if (!toasts.get(i).leaving && ++staying > maxToasts) toasts.setProperty(i, "leaving", true)
  }

  // takes the toast away, the notification stays in the list
  function leave(eid): void {
    for (let i = 0; i < toasts.count; i++)
      if (toasts.get(i).eid === eid) toasts.setProperty(i, "leaving", true)
  }

  function gone(eid): void {
    for (let i = toasts.count - 1; i >= 0; i--)
      if (toasts.get(i).eid === eid && toasts.get(i).leaving) toasts.remove(i)
    if (toasts.count === 0) current = null
    // ours are not kept
    const idx = findEntry(eid)
    if (idx !== -1 && notifications[idx].own) {
      notifications.splice(idx, 1)
      syncReversed()
      notificationsChanged()
    }
  }

  // tells the app that we are done with it
  function close(entry): void {
    const n = entry.notif
    entry.notif = null
    if (n) n.dismiss()
  }

  function entryOf(eid) {
    const idx = findEntry(eid)
    return idx === -1 ? null : notifications[idx]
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
    leave(entry._id)
    close(entry)
    syncReversed()
    notificationsChanged()
  }

  // click: open the chat, tab or app it came from
  function activate(target): void {
    const idx = findEntry(target)
    if (idx === -1) return
    const entry = notifications[idx]
    if (entry.own) { if (entry.open) entry.open() }
    else opener.open(entry)
    dismiss(entry)
  }

  // one of its buttons ("Reply", "Mark as read"...)
  function run(eid, action): void {
    const entry = entryOf(eid)
    action.invoke()
    if (entry) dismiss(entry)
  }

  NotificationOpener { id: opener }
  NotificationHistory { id: store }

  function clearAll(): void {
    const all = notifications
    notifications = []
    for (const entry of all) { leave(entry._id); close(entry) }
    notificationsReversed = []
    notificationsChanged()
  }
}
