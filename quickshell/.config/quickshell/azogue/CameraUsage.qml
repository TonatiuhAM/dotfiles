import QtQuick
import Quickshell
import Quickshell.Io

// Whether some program is using a camera right now, see scripts/camera-watch.sh.
Scope {
  id: root
  property bool enabled: true
  property bool active: false

  Process {
    running: root.enabled
    // ends with the shell, even if that one is killed without warning
    command: ["setpriv", "--pdeathsig", "TERM", Quickshell.shellDir + "/scripts/camera-watch.sh"]
    stdout: SplitParser { onRead: (line) => root.active = line.trim() === "1" }
    onRunningChanged: if (!running) root.active = false
  }
}
