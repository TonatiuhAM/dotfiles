import Quickshell
import Quickshell.Io
import QtQuick

// Every notification that arrived, also after it is dismissed and across restarts, plus what
// the user decided about them (do not disturb, muted apps). NotificationHistoryPanel.qml
// shows it. Kept in ~/.local/state, in a folder only the user can read.
Item {
  id: root

  readonly property string dir: Quickshell.env("HOME") + "/.local/state/chillpill"
  property int maxItems: 300

  // newest first: { id, key, name, summary, body, origin, appName, desktopEntry, appIcon,
  // image, time, count }. Items are replaced, never changed in place
  property var items: []
  property var muted: [] // keys of apps that only go to the history
  property bool dnd: false
  property bool loaded: false

  // WhatsApp and other sites arrive in the browser's name: each one is its own group
  function keyOf(entry): string {
    if (/whatsapp/i.test([entry.origin, entry.appName, entry.desktopEntry].join(" "))) return "whatsapp"
    return (entry.origin || entry.desktopEntry || entry.appName || "?").toLowerCase()
  }

  function nameOf(entry): string {
    if (keyOf(entry) === "whatsapp") return "WhatsApp"
    if (entry.origin) return entry.origin.replace(/^www\./, "")
    const app = entry.desktopEntry || entry.appName || ""
    const de = app !== "" ? DesktopEntries.heuristicLookup(app) : null
    if (de && de.name) return de.name
    const name = entry.appName || "Sistema"
    return name.charAt(0).toUpperCase() + name.slice(1)
  }

  // new, repeated or updated by its app
  function record(entry): void {
    const item = {
      id: entry.hid, key: keyOf(entry), name: nameOf(entry),
      summary: entry.baseSummary, body: entry.body, origin: entry.origin,
      appName: entry.appName, desktopEntry: entry.desktopEntry, appIcon: lasting(entry.appIcon) ? entry.appIcon : "",
      image: lasting(entry.image) ? entry.image : "",
      time: entry.receivedTime.getTime(), count: entry.count
    }
    const old = items.find(i => i.id === item.id)
    if (old && item.image === "") item.image = old.image
    const list = [item].concat(items.filter(i => i.id !== item.id))
    const extra = list.splice(maxItems)
    items = list
    forgetImages(extra)
    save()
    if (item.image === "" && isTemporary(entry.image)) copyImage(item.id, pathOf(entry.image))
  }

  function remove(ids): void {
    const gone = items.filter(i => ids.includes(i.id))
    items = items.filter(i => !ids.includes(i.id))
    forgetImages(gone)
    save()
  }

  function setMuted(key, on): void {
    muted = on ? muted.concat([key]) : muted.filter(k => k !== key)
    save()
  }

  onDndChanged: save()

  // --- pictures: most of them (a contact's photo) only exist while the notification does ---
  // Quickshell gives a picture that is a file as "image://icon/" + its path
  function pathOf(image): string { return (image || "").replace(/^(image:\/\/icon\/|file:\/\/)(?=\/)/, "") }
  function isTemporary(image): bool { return pathOf(image).startsWith("/tmp/") }
  function lasting(image): bool {
    return !!image && !image.startsWith("image://qsimage") && !isTemporary(image)
  }

  // browsers leave the photo in /tmp and delete it as soon as the notification closes, so it
  // is copied on arrival. Shown only once the copy is complete
  function copyImage(hid, path): void {
    copier.createObject(root, { hid: hid, from: path, running: true })
  }
  Component {
    id: copier
    Process {
      property string hid
      property string from
      readonly property string to: root.dir + "/images/" + hid + ".png"
      command: ["cp", "--", from, to]
      onExited: (code) => {
        if (code === 0) root.setImage(hid, to)
        destroy()
      }
    }
  }

  function setImage(hid, path): void {
    if (!items.some(i => i.id === hid)) { Quickshell.execDetached(["rm", "-f", "--", path]); return }
    items = items.map(i => i.id === hid ? Object.assign({}, i, { image: "file://" + path }) : i)
    save()
  }

  // `picture` is the Image that is showing it
  function keepImage(hid, picture): void {
    const item = items.find(i => i.id === hid)
    if (!item || item.image !== "") return
    const path = dir + "/images/" + hid + ".png"
    picture.grabToImage(result => {
      if (!result.saveToFile(path)) return
      setImage(hid, path)
    }, Qt.size(96, 96))
  }

  function forgetImages(gone): void {
    const own = "file://" + dir + "/images/"
    const files = gone.map(i => i.image).filter(i => i.startsWith(own)).map(i => i.slice(7))
    if (files.length > 0) Quickshell.execDetached(["rm", "-f", "--"].concat(files))
  }

  // --- disk ---
  function save(): void { if (loaded) saveTimer.restart() }

  Timer {
    id: saveTimer
    interval: 400
    onTriggered: file.setText(JSON.stringify({ dnd: root.dnd, muted: root.muted, items: root.items }))
  }

  Process {
    command: ["sh", "-c", 'mkdir -p "$1/images" && chmod 700 "$1"', "sh", root.dir]
    running: true
    onExited: file.path = root.dir + "/notifications.json"
  }

  FileView {
    id: file
    printErrors: false
    onLoaded: {
      if (root.loaded) return
      const early = root.items.length > 0
      try {
        const data = JSON.parse(text())
        // some may have arrived before this finished
        root.items = root.items.concat(data.items || []).slice(0, root.maxItems)
          // saved before the photos were copied: theirs no longer exist
          .map(i => Object.assign({}, i, { image: root.lasting(i.image) ? i.image : "", appIcon: root.lasting(i.appIcon) ? i.appIcon : "" }))
        root.muted = data.muted || []
        root.dnd = data.dnd === true
      } catch (e) {
        console.warn("notification history unreadable, starting a new one:", e)
      }
      root.loaded = true
      if (early) root.save()
    }
    onLoadFailed: { root.loaded = true; if (root.items.length > 0) root.save() } // first time
  }
}
