import QtQuick
import Quickshell
import Quickshell.Io

// What scripts/capture.sh does (a screenshot, a color), told through a file it writes.
Scope {
  id: root

  signal captured(string path, int width, int height)
  signal colorPicked(string color)
  signal saved(string path, string source, int width, int height)
  signal saveFailed()

  readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/chillpill"
  readonly property string script: Quickshell.shellDir + "/scripts/capture.sh"
  property string last: ""
  property bool primed: false // what was there before the shell started is old

  function run(args): void { Quickshell.execDetached([script].concat(args)) }

  // --- the one in the editor ---
  property string editing: ""
  property string blurred: ""    // ready a moment later
  property string exportFile: "" // named like the captures, so the script cleans it up too
  function edit(path): void {
    if (editing !== "") return
    blurred = ""
    exportFile = dir + "/captures/captura-" + Date.now() + "-editada.png"
    blurProc.target = dir + "/captures/blur-" + Date.now() + ".png"
    blurProc.command = [script, "blur", path, blurProc.target]
    editing = path
    blurProc.running = true
  }
  function endEdit(): void {
    editing = ""
    blurred = ""
    Quickshell.execDetached(["rm", "-f", "--", blurProc.target])
  }
  Process {
    id: blurProc
    property string target
    onExited: (code) => { if (code === 0 && root.editing !== "") root.blurred = target }
  }

  function save(path, width, height): void {
    saveProc.source = path
    saveProc.size = Qt.size(width, height)
    saveProc.command = [script, "save", path]
    saveProc.running = true
  }
  Process {
    id: saveProc
    property string source
    property size size
    stdout: StdioCollector { id: savedPath }
    onExited: (code) => {
      const to = savedPath.text.trim()
      if (code === 0 && to !== "") root.saved(to, source, size.width, size.height)
      else root.saveFailed()
    }
  }

  Process {
    running: true
    command: ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1" && touch "$1/event"', "sh", root.dir]
    onExited: file.path = root.dir + "/event"
  }

  FileView {
    id: file
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      let event = null
      try { event = JSON.parse(text()) } catch (e) {} // empty, or half written: it changes again
      const fresh = root.primed
      root.primed = true
      if (!event || event.id === root.last) return
      root.last = event.id
      if (!fresh) return
      if (event.type === "capture") root.captured(event.path, event.width, event.height)
      else if (event.type === "color") root.colorPicked(event.color)
    }
  }
}
