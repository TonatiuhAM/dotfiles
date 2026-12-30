import Quickshell
import Quickshell.Wayland
import QtQuick

// What happens when a notification is clicked: tell the app (its "default" action, so it
// opens the right chat or tab) and bring its window to the front. The second part is up to
// us, Hyprland doesn't let apps raise themselves. If there is no window, open the app.
Item {
  id: root

  // WhatsApp Web installed as an app in Vivaldi
  readonly property string whatsappApp: "hnpfjngllnobngcgfapefoaidbinmjnm"

  property var job: null

  function open(entry): void {
    const titles = new Map()
    for (const w of ToplevelManager.toplevels.values) titles.set(w, w.title)

    let told = false
    const n = entry.notif // null if the app already closed the notification
    if (n && n.actions) {
      for (let i = 0; i < n.actions.length; i++) {
        if (n.actions[i].identifier !== "default") continue
        told = true
        n.actions[i].invoke()
        break
      }
    }
    job = { entry: entry, titles: titles, told: told, tries: 0 }
    search.restart()
  }

  function isWhatsapp(entry): bool {
    return /whatsapp/i.test([entry.origin, entry.appName, entry.desktopEntry].join(" "))
  }

  function plain(text): string { return (text || "").toLowerCase().replace(/[^a-z0-9]/g, "") }

  function belongs(w, entry): bool {
    const id = plain(w.appId)
    if (id === "") return false
    return [entry.desktopEntry, entry.appName].some(name => {
      const p = plain(name)
      return p.length > 2 && (id.includes(p) || p.includes(id))
    })
  }

  // how sure we are that this is the window: 0 = it isn't, 1 = right app, more = right one
  function score(w): int {
    const e = job.entry
    if (isWhatsapp(e))
      return (w.appId || "").includes(whatsappApp) ? 9 : /whatsapp/i.test(w.title) ? 8 : 0
    if (!belongs(w, e)) return 0
    let s = 1
    // the app has just switched to another tab in it
    if (job.told && job.titles.has(w) && job.titles.get(w) !== w.title) s += 2
    // Claude Code in a terminal: it writes its state in the title ("✳ task", "◐ task")
    if (/claude/i.test(e.summary) && /claude|^[✳✻✶✢✽·◐◓◑◒\u2800-\u28ff]/i.test(w.title)) s += 4
    const site = (e.origin || "").split(".").slice(-2, -1)[0] || ""
    if (site.length > 2 && plain(w.title).includes(plain(site))) s += 4
    return s
  }

  function launch(): void {
    const e = job.entry
    const app = isWhatsapp(e) ? DesktopEntries.byId("vivaldi-" + whatsappApp + "-Default") : null
    if (app) app.execute()
    else if (isWhatsapp(e)) Qt.openUrlExternally("https://web.whatsapp.com")
    else if (e.origin !== "") Qt.openUrlExternally("https://" + e.origin)
    else {
      const de = DesktopEntries.heuristicLookup(e.desktopEntry || e.appName || "")
      if (de) de.execute()
    }
  }

  // the app needs a moment to switch tabs or open a window of its own
  Timer {
    id: search
    interval: 100
    repeat: true
    onTriggered: {
      const job = root.job
      job.tries++
      if (job.told && job.tries < 3) return

      let best = null, bestScore = 0, rivals = 0
      for (const w of ToplevelManager.toplevels.values) {
        const s = root.score(w)
        if (s > 0) rivals++
        if (s > bestScore) { best = w; bestScore = s }
      }
      // several windows of the app and no clue yet: wait a bit more
      if (best && (bestScore > 1 || rivals === 1 || job.tries >= 8)) {
        stop()
        best.activate()
      } else if (!best && job.tries >= (job.told ? 15 : 1)) {
        stop()
        root.launch()
      }
    }
  }
}
