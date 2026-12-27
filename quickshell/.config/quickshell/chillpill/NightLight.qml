import Quickshell
import Quickshell.Io
import QtQuick

// Warmer screen, with hyprsunset: it lasts as long as the process, which goes away with it
Item {
  id: root
  property alias on: saved.on
  property int temperature: 4000

  PersistentProperties {
    id: saved
    reloadableId: "nightLight"
    property bool on: false
  }

  Process {
    command: ["hyprsunset", "-t", String(root.temperature)]
    running: saved.on
    // it couldn't start, or somebody closed it
    onExited: saved.on = false
  }
}
